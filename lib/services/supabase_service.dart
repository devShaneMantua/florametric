import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sensor_reading.dart';

class SupabaseService {
  static final SupabaseClient _client = Supabase.instance.client;

  static Future<SensorReading?> fetchLatest(SensorType sensor) async {
    final response = await _client
        .from('iot_readings')
        .select('sensor, reading, created_at')
        .eq('sensor', sensor.name)
        .order('created_at', ascending: false)
        .limit(1);

    if (response.isEmpty) return null;
    return SensorReading.fromMap(response.first as Map<String, dynamic>);
  }

  static Future<Map<SensorType, SensorReading?>> fetchAllLatest() async {
    final results = await Future.wait([
      fetchLatest(SensorType.light),
      fetchLatest(SensorType.humidity),
      fetchLatest(SensorType.soil),
    ]);
    return {
      SensorType.light:    results[0],
      SensorType.humidity: results[1],
      SensorType.soil:     results[2],
    };
  }

  static Future<List<SensorReading>> fetchHistory(SensorType sensor) async {
    final response = await _client
        .from('iot_readings')
        .select('sensor, reading, created_at')
        .eq('sensor', sensor.name)
        .order('created_at', ascending: false)
        .limit(20);

    return (response as List<dynamic>)
        .map((row) => SensorReading.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  static RealtimeChannel subscribeToInserts(
      void Function(SensorReading) onInsert) {
    return _client
        .channel('public:iot_readings')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'iot_readings',
          callback: (payload) {
            try {
              onInsert(SensorReading.fromMap(payload.newRecord));
            } catch (_) {}
          },
        )
        .subscribe();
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
      SensorType.light:    {},
      SensorType.humidity: {},
      SensorType.soil:     {},
    };

    for (final row in rows) {
      try {
        final sensor = SensorType.fromString(row['sensor'] as String);
        final reading = (row['reading'] as num).toDouble().clamp(0.0, 100.0);
        final dt = DateTime.parse(row['created_at'] as String).toLocal();
        final dayIndex = dt.weekday - 1; // Monday=0
        grouped[sensor]!.putIfAbsent(dayIndex, () => []).add((reading as num).toDouble());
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
}
