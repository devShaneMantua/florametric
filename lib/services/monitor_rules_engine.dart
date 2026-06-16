import '../models/plant_profiles.dart';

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

class MonitorRulesEngine {
  // Light: lower % means higher physical intensity.
  static LightState classifyLightPct(int lightPct) {
    // <= 30% treated as high-intensity exposure.
    return (lightPct <= 30) ? LightState.highIntensity : LightState.normal;
  }

  // Soil: lower % means wetter soil (inverted).
  static MoistureState classifySoilPct(int soilPct) {
    if (soilPct <= 30) return MoistureState.wet;
    if (soilPct <= 60) return MoistureState.moist;
    return MoistureState.dry;
  }

  static List<MonitorRecommendation> recommend({
    required PlantProfileSelection profile,
    required MonitorDurations durationsToday,
  }) {
    final recs = <MonitorRecommendation>[];

    // Sunlight expected "high intensity" duration.
    final expectedHighLight = switch (profile.sunlight) {
      SunlightProfile.high => const Duration(hours: 4),
      SunlightProfile.low => const Duration(hours: 1),
    };

    final tooMuchHighLight = switch (profile.sunlight) {
      SunlightProfile.low => const Duration(hours: 2),
      SunlightProfile.high => const Duration(hours: 7),
    };

    final highLight = durationsToday.highLight;
    if (highLight < expectedHighLight) {
      recs.add(MonitorRecommendation(
        title: 'Sunlight low today',
        level: MonitorRecommendationLevel.info,
        message:
            'High-intensity light time is ${_fmt(highLight)}. For a ${profile.sunlight.name} sunlight plant, aim for about ${_fmt(expectedHighLight)}. Try moving closer to a brighter window or extending grow light time.',
      ));
    } else if (highLight > tooMuchHighLight) {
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
    // Remember: soilPct lower = wetter.
    final dry = durationsToday.dry;
    final wet = durationsToday.wet;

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

    if (dry > maxDry) {
      recs.add(MonitorRecommendation(
        title: 'Soil has been dry for a while',
        level: profile.water == WaterProfile.low
            ? MonitorRecommendationLevel.info
            : MonitorRecommendationLevel.warning,
        message:
            'Dry time is ${_fmt(dry)} today. For a ${profile.water.name} water plant, try to keep dry time under ${_fmt(maxDry)}. Water soon or check sensor placement.',
      ));
    }

    if (wet > maxWet) {
      recs.add(MonitorRecommendation(
        title: 'Soil staying wet too long',
        level: profile.water == WaterProfile.high
            ? MonitorRecommendationLevel.info
            : MonitorRecommendationLevel.warning,
        message:
            'Wet time is ${_fmt(wet)} today. For a ${profile.water.name} water plant, consider reducing watering frequency or improving drainage/airflow.',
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
