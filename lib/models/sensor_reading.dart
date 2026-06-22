import 'package:flutter/material.dart';
import '../config/sensor_calibration.dart';
import '../theme.dart';

enum SensorType {
  light,
  humidity,
  soil,
  temperature;

  String get displayName {
    switch (this) {
      case SensorType.light:       return 'Light';
      case SensorType.humidity:    return 'Humidity';
      case SensorType.soil:        return 'Soil';
      case SensorType.temperature: return 'Temperature';
    }
  }

  // Desktop card label (all-caps, short)
  String get desktopLabel {
    switch (this) {
      case SensorType.light:       return 'LIGHT LEVEL';
      case SensorType.humidity:    return 'HUMIDITY';
      case SensorType.soil:        return 'SOIL MOISTURE';
      case SensorType.temperature: return 'TEMPERATURE';
    }
  }

  String get subtitle {
    switch (this) {
      case SensorType.light:       return 'Solar Intensity';
      case SensorType.humidity:    return 'Air moisture';
      case SensorType.soil:        return 'Root moisture';
      case SensorType.temperature: return 'Air temperature';
    }
  }

  IconData get icon {
    switch (this) {
      case SensorType.light:       return Icons.wb_sunny_rounded;
      case SensorType.humidity:    return Icons.water_drop_rounded;
      case SensorType.soil:        return Icons.grass_rounded;
      case SensorType.temperature: return Icons.device_thermostat_rounded;
    }
  }

  String get unit {
    switch (this) {
      case SensorType.light:       return '%';
      case SensorType.humidity:    return '%';
      case SensorType.soil:        return '%';
      case SensorType.temperature: return '°C';
    }
  }

  String adviceFor(ReadingStatus status) {
    switch (this) {
      case SensorType.light:
        switch (status) {
          case ReadingStatus.good:
            return 'Light is within the ideal range for this plant profile.';
          case ReadingStatus.low:
            return 'Light is below the ideal range. Consider increasing exposure (brighter location or longer grow light time).';
          case ReadingStatus.high:
            return 'Light is above the ideal range. Consider reducing direct exposure (diffuse light or move back from the window).';
          case ReadingStatus.critical:
            return 'Light is far outside the ideal range. Adjust placement to avoid stress.';
        }
      case SensorType.humidity:
        switch (status) {
          case ReadingStatus.good:
            return 'Humidity is within the ideal range for this plant profile.';
          case ReadingStatus.low:
            return 'Humidity is below ideal. Consider misting, a pebble tray, or a humidifier.';
          case ReadingStatus.high:
            return 'Humidity is above ideal. Increase airflow and reduce enclosed moisture.';
          case ReadingStatus.critical:
            return 'Humidity is far outside the ideal range. Adjust environment to reduce stress.';
        }
      case SensorType.soil:
        switch (status) {
          case ReadingStatus.good:
            return 'Soil moisture is within the ideal range for this plant profile.';
          case ReadingStatus.low:
            return 'Soil is drier than ideal. Consider watering soon.';
          case ReadingStatus.high:
            return 'Soil is wetter than ideal. Reduce watering or improve drainage.';
          case ReadingStatus.critical:
            return 'Soil moisture is far outside the ideal range. Adjust watering/drainage to avoid damage.';
        }
      case SensorType.temperature:
        switch (status) {
          case ReadingStatus.good:
            return 'Temperature is within the ideal range for this plant profile.';
          case ReadingStatus.low:
            return 'Temperature is below ideal. Avoid drafts and consider warming the area.';
          case ReadingStatus.high:
            return 'Temperature is above ideal. Provide shade/airflow and avoid heat sources.';
          case ReadingStatus.critical:
            return 'Temperature is far outside the ideal range. Act quickly to prevent stress.';
        }
    }
  }

  static SensorType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'light':
        return SensorType.light;
      case 'humidity':
        return SensorType.humidity;
      case 'soil':
      case 'soil_moisture':
        return SensorType.soil;
      case 'temperature':
        return SensorType.temperature;
      default:
        throw ArgumentError('Unknown sensor: $value');
    }
  }
}

enum ReadingStatus {
  good,
  low,
  high,
  critical;

  String get label {
    switch (this) {
      case ReadingStatus.good:     return 'Optimal';
      case ReadingStatus.low:      return 'Low';
      case ReadingStatus.high:     return 'High';
      case ReadingStatus.critical: return 'Critical';
    }
  }

  String labelFor(SensorType sensor) {
    // Keep existing UX: show "Healthy" for soil when in optimal range.
    if (this == ReadingStatus.good && sensor == SensorType.soil) return 'Healthy';
    return label;
  }

  Color get bright {
    switch (this) {
      case ReadingStatus.good:     return AppTheme.goodColor;
      case ReadingStatus.low:      return AppTheme.lowColor;
      case ReadingStatus.high:     return AppTheme.lowColor;
      case ReadingStatus.critical: return AppTheme.critColor;
    }
  }

  Color get dim => bright; // same in light theme

  Color get container {
    switch (this) {
      case ReadingStatus.good:     return AppTheme.goodContainer;
      case ReadingStatus.low:      return AppTheme.lowContainer;
      case ReadingStatus.high:     return AppTheme.lowContainer;
      case ReadingStatus.critical: return AppTheme.critContainer;
    }
  }

  Color get onContainer {
    switch (this) {
      case ReadingStatus.good:     return AppTheme.goodOnContainer;
      case ReadingStatus.low:      return AppTheme.lowColor;
      case ReadingStatus.high:     return AppTheme.lowColor;
      case ReadingStatus.critical: return AppTheme.critOnContainer;
    }
  }

  // Icon shown in the advice banner
  IconData get adviceIcon {
    switch (this) {
      case ReadingStatus.good:     return Icons.check_circle_outline_rounded;
      case ReadingStatus.low:      return Icons.info_outline_rounded;
      case ReadingStatus.high:     return Icons.info_outline_rounded;
      case ReadingStatus.critical: return Icons.info_outline_rounded;
    }
  }

  static ReadingStatus fromPercentage(int pct) {
    // Temperature isn't really a percentage, but we still map to a 0-100 scale
    // for UI consistency. Keep thresholds as-is.
    if (pct <= 30) return ReadingStatus.critical;
    if (pct <= 60) return ReadingStatus.low;
    return ReadingStatus.good;
  }

  static ReadingStatus fromTemperatureC(double c) {
    // Reasonable houseplant comfort band (rough heuristic)
    if (c < 10) return ReadingStatus.critical;
    if (c < 18) return ReadingStatus.low;
    return ReadingStatus.good;
  }
}

class SensorReading {
  final SensorType sensor;

  /// Numeric reading as received (or parsed) from Supabase.
  ///
  /// - For light/humidity/soil this is expected to be 0–100.
  /// - For temperature this is expected to be degrees C.
  final double value;

  final DateTime createdAt;

  const SensorReading({
    required this.sensor,
    required this.value,
    required this.createdAt,
  });

  int get percentage {
    // Gauge scale (0–100). For temperature, map 0–40°C to fill the arc.
    if (sensor == SensorType.temperature) {
      final pct = ((value / 40.0) * 100.0).round();
      return pct.clamp(0, 100);
    }
    return value.round().clamp(0, 100);
  }

  /// Human-readable metric for labels (actual °C for temperature, % for others).
  String get displayValue => switch (sensor) {
        SensorType.temperature =>
          value % 1 == 0 ? '${value.round()}' : value.toStringAsFixed(1),
        _ => '$percentage',
      };

  ReadingStatus get status {
    if (sensor == SensorType.temperature) {
      return ReadingStatus.fromTemperatureC(value);
    }
    return ReadingStatus.fromPercentage(percentage);
  }

  factory SensorReading.fromMap(Map<String, dynamic> map) {
    final sensor = SensorType.fromString(map['sensor'] as String);

    // Friend's table returns reading as a string.
    // - temperature looks like "0.40" (float)
    // - soil_moisture looks like "2527" (raw ADC)
    final dynamic rawReading = map['reading'];
    final double readingValue = switch (rawReading) {
      num n => n.toDouble(),
      String s => double.tryParse(s) ?? 0.0,
      _ => 0.0,
    };

    // Normalize raw values to keep the existing UI (0–100) meaningful.
    final double normalizedValue = switch (sensor) {
      SensorType.soil => _soilRawToPercent(readingValue).toDouble(),
      // If your temperature is already in °C, remove this scaling.
      SensorType.temperature => readingValue,
      _ => readingValue,
    };

    return SensorReading(
      sensor: sensor,
      value: normalizedValue,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  static int _soilRawToPercent(double raw) {
    // Linear remap between calibrated wet/dry endpoints.
    // Lower ADC raw = wetter soil (capacitive sensor: more water = higher capacitance = lower ADC).
    // Higher % = wetter soil.
    // raw <= soilWetRaw (≤1300) → 100% (wet)
    // raw >= soilDryRaw (≥2400) → 0%  (dry)
    final span = SensorCalibration.soilDryRaw - SensorCalibration.soilWetRaw;
    if (span <= 0) return 0;
    final pct =
        (((SensorCalibration.soilDryRaw - raw) / span) * 100.0).round();
    return pct.clamp(0, 100);
  }
}