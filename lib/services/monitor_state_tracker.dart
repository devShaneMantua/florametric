import 'package:shared_preferences/shared_preferences.dart';

import '../models/plant_profiles.dart';
import 'monitor_rules_engine.dart';

class MonitorStateSnapshot {
  final DateTime timestamp;
  final int? lightPct;
  final int? soilPct;

  const MonitorStateSnapshot({
    required this.timestamp,
    required this.lightPct,
    required this.soilPct,
  });
}

class MonitorStateTracker {
  // Persisted fields are "today" accumulators.
  static const _keyDate = 'monitor_agg_date_v1';
  static const _keyHighLightMs = 'monitor_high_light_ms_v1';
  static const _keyWetMs = 'monitor_wet_ms_v1';
  static const _keyMoistMs = 'monitor_moist_ms_v1';
  static const _keyDryMs = 'monitor_dry_ms_v1';
  static const _keyLastTs = 'monitor_last_ts_v1';
  static const _keyLastLightPct = 'monitor_last_light_pct_v1';
  static const _keyLastSoilPct = 'monitor_last_soil_pct_v1';

  static String _dateKey(DateTime dt) => '${dt.year}-${dt.month}-${dt.day}';

  /// Update the accumulator using the previous snapshot and the time delta.
  ///
  /// Call this when new readings arrive (or periodically). It will:
  /// - roll over at local day boundary
  /// - accumulate durations based on last known state
  /// - store new snapshot values
  static Future<void> update({
    required int? lightPct,
    required int? soilPct,
    required DateTime now,
    required PlantProfileSelection profile,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final todayKey = _dateKey(now.toLocal());
    final storedDay = prefs.getString(_keyDate);

    // If day changed, reset accumulators.
    if (storedDay == null || storedDay != todayKey) {
      await prefs.setString(_keyDate, todayKey);
      await prefs.setInt(_keyHighLightMs, 0);
      await prefs.setInt(_keyWetMs, 0);
      await prefs.setInt(_keyMoistMs, 0);
      await prefs.setInt(_keyDryMs, 0);
      await prefs.remove(_keyLastTs);
      await prefs.remove(_keyLastLightPct);
      await prefs.remove(_keyLastSoilPct);
    }

    final lastTsMs = prefs.getInt(_keyLastTs);
    final lastLight = prefs.getInt(_keyLastLightPct);
    final lastSoil = prefs.getInt(_keyLastSoilPct);

    if (lastTsMs != null) {
      final lastTs = DateTime.fromMillisecondsSinceEpoch(lastTsMs);
      var delta = now.difference(lastTs);

      // Guard: if delta is huge (app suspended), cap to avoid nonsense.
      if (delta > const Duration(minutes: 15)) {
        delta = const Duration(minutes: 15);
      }

      // Accumulate based on the previous known state.
      if (lastLight != null) {
        final lightState = MonitorRulesEngine.classifyLightPct(lastLight);
        if (lightState == LightState.highIntensity) {
          final prev = prefs.getInt(_keyHighLightMs) ?? 0;
          await prefs.setInt(_keyHighLightMs, prev + delta.inMilliseconds);
        }
      }

      if (lastSoil != null) {
        final moistState = MonitorRulesEngine.classifySoilPct(lastSoil);

        // Keep a per-profile view of moisture behavior without changing
        // the stored buckets: just reinterpret with profile when we generate
        // recommendations. We still track wet/moist/dry durations here.
        if (moistState == MoistureState.wet) {
          final prev = prefs.getInt(_keyWetMs) ?? 0;
          await prefs.setInt(_keyWetMs, prev + delta.inMilliseconds);
        } else if (moistState == MoistureState.moist) {
          final prev = prefs.getInt(_keyMoistMs) ?? 0;
          await prefs.setInt(_keyMoistMs, prev + delta.inMilliseconds);
        } else {
          final prev = prefs.getInt(_keyDryMs) ?? 0;
          await prefs.setInt(_keyDryMs, prev + delta.inMilliseconds);
        }
      }
    }

    await prefs.setInt(_keyLastTs, now.millisecondsSinceEpoch);
    if (lightPct != null) await prefs.setInt(_keyLastLightPct, lightPct);
    if (soilPct != null) await prefs.setInt(_keyLastSoilPct, soilPct);
  }

  static Future<MonitorDurations> readToday() async {
    final prefs = await SharedPreferences.getInstance();

    final highLight = Duration(milliseconds: prefs.getInt(_keyHighLightMs) ?? 0);
    final wet = Duration(milliseconds: prefs.getInt(_keyWetMs) ?? 0);
    final moist = Duration(milliseconds: prefs.getInt(_keyMoistMs) ?? 0);
    final dry = Duration(milliseconds: prefs.getInt(_keyDryMs) ?? 0);

    return MonitorDurations(
      highLight: highLight,
      wet: wet,
      moist: moist,
      dry: dry,
    );
  }

  static Future<void> resetToday() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHighLightMs, 0);
    await prefs.setInt(_keyWetMs, 0);
    await prefs.setInt(_keyMoistMs, 0);
    await prefs.setInt(_keyDryMs, 0);
  }
}
