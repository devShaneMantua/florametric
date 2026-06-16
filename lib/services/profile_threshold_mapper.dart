import '../models/plant_profiles.dart';
import '../models/sensor_reading.dart';

class IdealRange {
  final double min;
  final double max;

  const IdealRange(this.min, this.max);
}

class PlantIdealRanges {
  final IdealRange lightPct;
  final IdealRange humidityPct;
  final IdealRange soilPct;
  final IdealRange tempC;

  const PlantIdealRanges({
    required this.lightPct,
    required this.humidityPct,
    required this.soilPct,
    required this.tempC,
  });
}

class ProfileThresholdMapper {
  static const double _warnBandPct = 15.0;

  static PlantIdealRanges idealFor(PlantProfileSelection p) {
    // These are the exact ranges you specified.
    return switch (p.name) {
      'Tropical (Bright / Moist)' => const PlantIdealRanges(
          lightPct: IdealRange(60, 80),
          humidityPct: IdealRange(60, 80),
          soilPct: IdealRange(55, 75),
          tempC: IdealRange(18, 28),
        ),
      'Tropical (Low light / Moist)' => const PlantIdealRanges(
          lightPct: IdealRange(20, 40),
          humidityPct: IdealRange(60, 80),
          soilPct: IdealRange(55, 75),
          tempC: IdealRange(18, 28),
        ),
      'Hardy (Bright / Moderate)' => const PlantIdealRanges(
          lightPct: IdealRange(60, 80),
          humidityPct: IdealRange(40, 60),
          soilPct: IdealRange(35, 55),
          tempC: IdealRange(15, 30),
        ),
      'Succulent (Bright / Dry)' => const PlantIdealRanges(
          lightPct: IdealRange(70, 90),
          humidityPct: IdealRange(20, 40),
          soilPct: IdealRange(15, 30),
          tempC: IdealRange(20, 35),
        ),
      'Shade (Low light / Dry)' => const PlantIdealRanges(
          lightPct: IdealRange(10, 25),
          humidityPct: IdealRange(30, 50),
          soilPct: IdealRange(20, 40),
          tempC: IdealRange(15, 25),
        ),
      _ => const PlantIdealRanges(
          lightPct: IdealRange(60, 80),
          humidityPct: IdealRange(60, 80),
          soilPct: IdealRange(55, 75),
          tempC: IdealRange(18, 28),
        ),
    };
  }

  static ReadingStatus statusFor({
    required PlantProfileSelection profile,
    required SensorReading reading,
  }) {
    final ideal = idealFor(profile);
    return switch (reading.sensor) {
      SensorType.light => _statusForValue(reading.percentage.toDouble(), ideal.lightPct),
      SensorType.humidity => _statusForValue(reading.percentage.toDouble(), ideal.humidityPct),
      SensorType.soil => _statusForValue(reading.percentage.toDouble(), ideal.soilPct),
      SensorType.temperature => _statusForValue(reading.value, ideal.tempC),
    };
  }

  static ReadingStatus _statusForValue(double v, IdealRange ideal) {
    if (v >= ideal.min && v <= ideal.max) return ReadingStatus.good;

    if (v < ideal.min) {
      final diffPct = ((ideal.min - v) / ideal.min) * 100.0;
      return diffPct <= _warnBandPct ? ReadingStatus.low : ReadingStatus.critical;
    }

    // v > ideal.max
    final diffPct = ((v - ideal.max) / ideal.max) * 100.0;
    return diffPct <= _warnBandPct ? ReadingStatus.high : ReadingStatus.critical;
  }
}
