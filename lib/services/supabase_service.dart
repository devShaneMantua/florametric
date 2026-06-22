import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sensor_reading.dart';
import '../models/plant_profiles.dart';
import '../services/monitor_rules_engine.dart';
import '../services/monitor_state_tracker.dart';
import '../config/sensor_calibration.dart';

class SupabaseService {
  static final SupabaseClient _client = Supabase.instance.client;

  static String _dbSensorKey(SensorType sensor) {
    // Map app sensor enums to your friend's DB sensor strings.
    return switch (sensor) {
      SensorType.soil => 'soil_moisture',
      _ => sensor.name,
    };
  }

  static Future<SensorReading?> fetchLatest(SensorType sensor) async {
    final response = await _client
        .from('iot_readings')
        .select('sensor, reading, created_at')
        .eq('sensor', _dbSensorKey(sensor))
        .order('created_at', ascending: false)
        .limit(1);

    if (response.isEmpty) return null;
    return SensorReading.fromMap(response.first as Map<String, dynamic>);
  }

  static Future<Map<SensorType, SensorReading?>> fetchAllLatest() async {
    // Friend's Supabase has different sensor names (e.g. "temperature").
    // Fetch the most recent reading for each sensor we support.
    final results = await Future.wait(SensorType.values.map(fetchLatest));
    return Map.fromEntries(
      SensorType.values.indexed.map((e) => MapEntry(e.$2, results[e.$1])),
    );
  }

  static Future<List<SensorReading>> fetchHistory(SensorType sensor) async {
    final response = await _client
        .from('iot_readings')
        .select('sensor, reading, created_at')
        .eq('sensor', _dbSensorKey(sensor))
        .order('created_at', ascending: false)
        .limit(20);

    return (response as List<dynamic>)
        .map((row) => SensorReading.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  static RealtimeChannel subscribeToInserts({
    required void Function(SensorReading) onInsert,
    required void Function(String status, String? error) onStatus,
  }) {
    final channel = _client
        .channel('public:iot_readings')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'iot_readings',
          callback: (payload) {
            try {
              // Realtime payload can carry DB sensor keys (e.g. "soil_moisture").
              // SensorReading.fromMap normalizes it to app SensorType.
              onInsert(SensorReading.fromMap(payload.newRecord));
            } catch (e) {
              onStatus('ERROR', 'Parse error: $e');
            }
          },
        )
        .subscribe((status, err) {
          // status is a RealtimeSubscribeStatus enum.
          // err is loosely typed; stringify it for display.
          onStatus(status.name, err?.toString());
        });

    return channel;
  }

  static Future<void> unsubscribe(RealtimeChannel channel) async {
    await _client.removeChannel(channel);
  }
}

// ─────────────────────────────────────────────────────────────
// Weekly stats for Statistics screen

class DailySensorStats {
  final double min;
  final double max;
  final double avg;
  final List<double?> dailyAvgs; // index 0=Mon, 6=Sun, null = no data

  const DailySensorStats({
    required this.min,
    required this.max,
    required this.avg,
    required this.dailyAvgs,
  });
}

extension WeeklyStatsService on SupabaseService {
  static Future<Map<SensorType, DailySensorStats>> fetchWeeklyStats() async {
    final client = Supabase.instance.client;

    // Compute the start of the current week (Monday) in UTC
    final now = DateTime.now().toUtc();
    final mondayOffset = now.weekday - 1; // Monday=1, so offset = weekday-1
    final monday = DateTime.utc(now.year, now.month, now.day)
        .subtract(Duration(days: mondayOffset));

    final response = await client
        .from('iot_readings')
        .select('sensor, reading, created_at')
        .gte('created_at', monday.toIso8601String())
        .order('created_at');

    final rows = response as List<dynamic>;

    // Group by sensor and day-of-week (0=Mon, 6=Sun)
    final Map<SensorType, Map<int, List<double>>> grouped = {
      for (final s in SensorType.values) s: {},
    };

    for (final row in rows) {
      try {
        final sensor = SensorType.fromString(row['sensor'] as String);

        // reading may be a string ("73.00", "2527", etc.)
        final dynamic rawReading = row['reading'];
        final double parsed = switch (rawReading) {
          num n => n.toDouble(),
          String s => double.tryParse(s) ?? double.nan,
          _ => double.nan,
        };
        if (parsed.isNaN) continue;

        // Normalize like the dashboard/model does.
        final double normalized = switch (sensor) {
          SensorType.soil => (() {
              // Use calibrated ADC endpoints: soilDryRaw (≥2400) → 0%, soilWetRaw (≤1300) → 100%
              final span = SensorCalibration.soilDryRaw - SensorCalibration.soilWetRaw;
              if (span <= 0) return 0.0;
              return (((SensorCalibration.soilDryRaw - parsed) / span) * 100.0).clamp(0.0, 100.0);
            })(),
          _ => parsed,
        };

        final dt = DateTime.parse(row['created_at'] as String).toLocal();
        final dayIndex = dt.weekday - 1; // Monday=0
        grouped[sensor]!.putIfAbsent(dayIndex, () => []).add(normalized.clamp(0.0, 100.0));
      } catch (_) {}
    }

    // Build stats for each sensor
    return Map.fromEntries(SensorType.values.map((sensor) {
      final byDay = grouped[sensor]!;
      final allValues = byDay.values.expand((l) => l).toList();

      final dailyAvgs = List<double?>.generate(7, (i) {
        final vals = byDay[i];
        if (vals == null || vals.isEmpty) return null;
        return vals.reduce((a, b) => a + b) / vals.length;
      });

      double min = 0, max = 0, avg = 0;
      if (allValues.isNotEmpty) {
        min = allValues.reduce((a, b) => a < b ? a : b);
        max = allValues.reduce((a, b) => a > b ? a : b);
        avg = allValues.reduce((a, b) => a + b) / allValues.length;
      }

      return MapEntry(
        sensor,
        DailySensorStats(min: min, max: max, avg: avg, dailyAvgs: dailyAvgs),
      );
    }));
  }

  // ─────────────────────────────────────────────────────────────
  /// Computes today's wet/moist/dry/high-light durations from the DB.
  ///
  /// Soil and light rows are fetched in two separate queries so each
  /// sensor's timeline is walked independently — no interleaving means
  /// no time deltas getting attributed to the wrong bucket.
  ///
  /// Logic per sensor:
  ///   soil_moisture rows  → classify each reading as wet/moist/dry,
  ///                         accumulate the gap to the *next* reading
  ///                         in that state.
  ///   light rows          → classify each reading as highIntensity/normal,
  ///                         accumulate the gap to the next reading.
  static Future<MonitorDurations> fetchTodayDurations({
    required PlantProfileSelection profile,
  }) async {
    final client = Supabase.instance.client;

    final now = DateTime.now().toUtc();
    final todayStart = DateTime.utc(now.year, now.month, now.day);

    // ── Fetch soil and light rows separately ──────────────────
    final soilFuture = client
        .from('iot_readings')
        .select('reading, created_at')
        .eq('sensor', 'soil_moisture')
        .gte('created_at', todayStart.toIso8601String())
        .order('created_at');

    final lightFuture = client
        .from('iot_readings')
        .select('reading, created_at')
        .eq('sensor', 'light')
        .gte('created_at', todayStart.toIso8601String())
        .order('created_at');

    final results = await Future.wait([soilFuture, lightFuture]);
    final soilRows  = results[0] as List<dynamic>;
    final lightRows = results[1] as List<dynamic>;

    // ── Helper: parse a raw reading value to double ───────────
    double? _parseReading(dynamic raw) {
      final double v = switch (raw) {
        num n  => n.toDouble(),
        String s => double.tryParse(s) ?? double.nan,
        _ => double.nan,
      };
      return v.isNaN ? null : v;
    }

    // ── Soil: wet / moist / dry ───────────────────────────────
    Duration wet   = Duration.zero;
    Duration moist = Duration.zero;
    Duration dry   = Duration.zero;

    DateTime? prevSoilTs;
    MoistureState? prevSoilState;

    for (final row in soilRows) {
      final raw = _parseReading(row['reading']);
      if (raw == null) continue;

      // Normalize ADC → 0–100 % using calibrated endpoints
      // soilDryRaw (≥2400) → 0% (dry), soilWetRaw (≤1300) → 100% (wet)
      final double soilSpan = SensorCalibration.soilDryRaw - SensorCalibration.soilWetRaw;
      final int soilPct = soilSpan <= 0
          ? 0
          : (((SensorCalibration.soilDryRaw - raw) / soilSpan) * 100.0).round().clamp(0, 100);
      final MoistureState state = MonitorRulesEngine.classifySoilPct(soilPct);
      final DateTime ts = DateTime.parse(row['created_at'] as String).toUtc();

      if (prevSoilTs != null && prevSoilState != null) {
        var delta = ts.difference(prevSoilTs!);
        // Cap gaps (device offline, app cold-start) to 15 min so a
        // single long gap doesn't dominate the totals.
        if (delta > const Duration(minutes: 15)) {
          delta = const Duration(minutes: 15);
        }
        // The time between prevTs and this ts was spent in prevState.
        switch (prevSoilState!) {
          case MoistureState.wet:   wet   += delta;
          case MoistureState.moist: moist += delta;
          case MoistureState.dry:   dry   += delta;
        }
      }

      prevSoilTs    = ts;
      prevSoilState = state;
    }

    // ── Light: high-intensity ─────────────────────────────────
    Duration highLight = Duration.zero;

    DateTime? prevLightTs;
    LightState? prevLightState;

    for (final row in lightRows) {
      final raw = _parseReading(row['reading']);
      if (raw == null) continue;

      final int lightPct = raw.round().clamp(0, 100);
      final LightState state = MonitorRulesEngine.classifyLightPct(lightPct);
      final DateTime ts = DateTime.parse(row['created_at'] as String).toUtc();

      if (prevLightTs != null && prevLightState != null) {
        var delta = ts.difference(prevLightTs!);
        if (delta > const Duration(minutes: 15)) {
          delta = const Duration(minutes: 15);
        }
        if (prevLightState == LightState.highIntensity) {
          highLight += delta;
        }
      }

      prevLightTs    = ts;
      prevLightState = state;
    }

    return MonitorDurations(
      highLight: highLight,
      wet: wet,
      moist: moist,
      dry: dry,
    );
  }
}