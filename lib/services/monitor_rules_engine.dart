import '../models/plant_profiles.dart';
import '../config/sensor_calibration.dart';

enum LightState { highIntensity, normal }

enum MoistureState { wet, moist, dry }

class MonitorDurations {
  final Duration highLight;
  final Duration wet;
  final Duration moist;
  final Duration dry;

  const MonitorDurations({
    required this.highLight,
    required this.wet,
    required this.moist,
    required this.dry,
  });
}

class MonitorRecommendation {
  final String title;
  final String message;
  final MonitorRecommendationLevel level;

  const MonitorRecommendation({
    required this.title,
    required this.message,
    required this.level,
  });
}

enum MonitorRecommendationLevel { good, info, warning }

/// Profile-derived duration limits shared by recommendations and pill colors.
class MonitorDurationThresholds {
  final Duration expectedHighLight;
  final Duration tooMuchHighLight;
  final Duration maxDry;
  final Duration maxWet;
  final Duration maxMoistWarn;
  final Duration maxMoistBad;

  const MonitorDurationThresholds({
    required this.expectedHighLight,
    required this.tooMuchHighLight,
    required this.maxDry,
    required this.maxWet,
    required this.maxMoistWarn,
    required this.maxMoistBad,
  });

  /// Dry/wet durations above this multiple of maxDry/maxWet are "bad".
  static const int excessBadMultiplier = 2;
}

enum MonitorPillLevel { good, warn, bad }

class MonitorRulesEngine {
  // Light: higher % means higher physical intensity (values are already percentage-based).
  static LightState classifyLightPct(int lightPct) {
    // > 80% treated as high-intensity exposure.
    return (lightPct > 80) ? LightState.highIntensity : LightState.normal;
  }

  // Soil: higher % means wetter soil (ADC raw remapped so low raw → high %).
  static MoistureState classifySoilPct(int soilPct) {
    if (soilPct >= 99) return MoistureState.wet;   // raw ≤ ~1311 (at/below wet calibration point)
    if (soilPct <= 1)  return MoistureState.dry;   // raw ≥ ~2389 (at/above dry calibration point)
    return MoistureState.moist;                    // raw 1301–2399 = everything in between
  }

  // Soil: classify directly from raw ADC value.
  // Preferred over classifySoilPct when raw is available — no rounding loss.
  // raw ≤ 1300 = wet, raw ≥ 2400 = dry, 1301–2399 = moist.
  static MoistureState classifySoilRaw(double raw) {
    if (raw <= SensorCalibration.soilWetRaw) return MoistureState.wet;
    if (raw >= SensorCalibration.soilDryRaw) return MoistureState.dry;
    return MoistureState.moist;
  }

  static MonitorDurationThresholds thresholdsFor(PlantProfileSelection profile) {
    final expectedHighLight = switch (profile.sunlight) {
      SunlightProfile.high => const Duration(hours: 4),
      SunlightProfile.low => const Duration(hours: 1),
    };

    final tooMuchHighLight = switch (profile.sunlight) {
      SunlightProfile.low => const Duration(hours: 2),
      SunlightProfile.high => const Duration(hours: 7),
    };

    final maxDry = switch (profile.water) {
      WaterProfile.high => const Duration(hours: 2),
      WaterProfile.medium => const Duration(hours: 6),
      WaterProfile.low => const Duration(hours: 12),
    };

    final maxWet = switch (profile.water) {
      WaterProfile.high => const Duration(hours: 12),
      WaterProfile.medium => const Duration(hours: 8),
      WaterProfile.low => const Duration(hours: 4),
    };

    // Prolonged moist with little wet/dry cycling may indicate poor drainage
    // or a sensor stuck in the mid-range.
    final (maxMoistWarn, maxMoistBad) = switch (profile.water) {
      WaterProfile.high => (
          const Duration(hours: 16),
          const Duration(hours: 20),
        ),
      WaterProfile.medium => (
          const Duration(hours: 10),
          const Duration(hours: 14),
        ),
      WaterProfile.low => (
          const Duration(hours: 6),
          const Duration(hours: 10),
        ),
    };

    return MonitorDurationThresholds(
      expectedHighLight: expectedHighLight,
      tooMuchHighLight: tooMuchHighLight,
      maxDry: maxDry,
      maxWet: maxWet,
      maxMoistWarn: maxMoistWarn,
      maxMoistBad: maxMoistBad,
    );
  }

  static Duration _scaled(Duration base, int multiplier) =>
      Duration(milliseconds: base.inMilliseconds * multiplier);

  /// Pill severity for a duration bucket, aligned with [thresholdsFor].
  static MonitorPillLevel pillLevelFor({
    required String pillKey,
    required PlantProfileSelection profile,
    required MonitorDurations durations,
  }) {
    final t = thresholdsFor(profile);

    switch (pillKey) {
      case 'highLight':
        final v = durations.highLight;
        if (v > t.tooMuchHighLight) return MonitorPillLevel.bad;
        if (v < t.expectedHighLight) return MonitorPillLevel.warn;
        return MonitorPillLevel.good;

      case 'dry':
        final v = durations.dry;
        if (v > _scaled(t.maxDry, MonitorDurationThresholds.excessBadMultiplier)) {
          return MonitorPillLevel.bad;
        }
        if (v > t.maxDry) return MonitorPillLevel.warn;
        return MonitorPillLevel.good;

      case 'wet':
        final v = durations.wet;
        if (v > _scaled(t.maxWet, MonitorDurationThresholds.excessBadMultiplier)) {
          return MonitorPillLevel.bad;
        }
        if (v > t.maxWet) return MonitorPillLevel.warn;
        return MonitorPillLevel.good;

      case 'moist':
        final v = durations.moist;
        if (v > t.maxMoistBad) return MonitorPillLevel.bad;
        if (v > t.maxMoistWarn) return MonitorPillLevel.warn;
        return MonitorPillLevel.good;

      default:
        return MonitorPillLevel.good;
    }
  }

  static List<MonitorRecommendation> recommend({
    required PlantProfileSelection profile,
    required MonitorDurations durationsToday,
  }) {
    final recs = <MonitorRecommendation>[];
    final t = thresholdsFor(profile);

    final highLight = durationsToday.highLight;
    if (highLight < t.expectedHighLight) {
      recs.add(MonitorRecommendation(
        title: 'Sunlight low today',
        level: MonitorRecommendationLevel.info,
        message:
            'High-intensity light time is ${_fmt(highLight)}. For a ${profile.sunlight.name} sunlight plant, aim for about ${_fmt(t.expectedHighLight)}. Try moving closer to a brighter window or extending grow light time.',
      ));
    } else if (highLight > t.tooMuchHighLight) {
      recs.add(MonitorRecommendation(
        title: 'Sunlight may be too strong',
        level: MonitorRecommendationLevel.warning,
        message:
            'High-intensity light time is ${_fmt(highLight)}. This may be too much for a ${profile.sunlight.name} sunlight plant. Consider diffusing direct sun or moving slightly away from the window.',
      ));
    } else {
      recs.add(MonitorRecommendation(
        title: 'Sunlight on track',
        level: MonitorRecommendationLevel.good,
        message: 'High-intensity exposure is ${_fmt(highLight)} today.',
      ));
    }

    // Water behavior expected durations.
    // Remember: soilPct higher = wetter.
    final dry = durationsToday.dry;
    final wet = durationsToday.wet;

    if (dry > t.maxDry) {
      recs.add(MonitorRecommendation(
        title: 'Soil has been dry for a while',
        level: profile.water == WaterProfile.low
            ? MonitorRecommendationLevel.info
            : MonitorRecommendationLevel.warning,
        message:
            'Dry time is ${_fmt(dry)} today. For a ${profile.water.name} water plant, try to keep dry time under ${_fmt(t.maxDry)}. Water soon or check sensor placement.',
      ));
    }

    if (wet > t.maxWet) {
      recs.add(MonitorRecommendation(
        title: 'Soil staying wet too long',
        level: profile.water == WaterProfile.high
            ? MonitorRecommendationLevel.info
            : MonitorRecommendationLevel.warning,
        message:
            'Wet time is ${_fmt(wet)} today. For a ${profile.water.name} water plant, consider reducing watering frequency or improving drainage/airflow.',
      ));
    }

    final moist = durationsToday.moist;
    if (moist > t.maxMoistWarn) {
      recs.add(MonitorRecommendation(
        title: 'Soil staying moist for a long time',
        level: profile.water == WaterProfile.low
            ? MonitorRecommendationLevel.warning
            : MonitorRecommendationLevel.info,
        message:
            'Moist time is ${_fmt(moist)} today. Soil may not be cycling between wet and dry — check drainage, watering frequency, or sensor placement.',
      ));
    }

    if (recs.length == 1) {
      // If only sunlight rec exists, add a water summary.
      recs.add(MonitorRecommendation(
        title: 'Moisture summary',
        level: MonitorRecommendationLevel.good,
        message:
            'Wet ${_fmt(wet)} · Moist ${_fmt(durationsToday.moist)} · Dry ${_fmt(dry)} today.',
      ));
    }

    return recs;
  }

  static String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h <= 0) return '${d.inMinutes}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }
}