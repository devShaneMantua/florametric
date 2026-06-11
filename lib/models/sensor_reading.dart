import 'package:flutter/material.dart';
import '../theme.dart';

enum SensorType {
  light,
  humidity,
  soil;

  String get displayName {
    switch (this) {
      case SensorType.light:    return 'Light';
      case SensorType.humidity: return 'Humidity';
      case SensorType.soil:     return 'Soil';
    }
  }

  // Desktop card label (all-caps, short)
  String get desktopLabel {
    switch (this) {
      case SensorType.light:    return 'LIGHT LEVEL';
      case SensorType.humidity: return 'HUMIDITY';
      case SensorType.soil:     return 'SOIL MOISTURE';
    }
  }

  String get subtitle {
    switch (this) {
      case SensorType.light:    return 'Solar Intensity';
      case SensorType.humidity: return 'Air moisture';
      case SensorType.soil:     return 'Root moisture';
    }
  }

  IconData get icon {
    switch (this) {
      case SensorType.light:    return Icons.wb_sunny_rounded;
      case SensorType.humidity: return Icons.water_drop_rounded;
      case SensorType.soil:     return Icons.grass_rounded;
    }
  }

  String get unit {
    switch (this) {
      case SensorType.light:    return '%';
      case SensorType.humidity: return '%';
      case SensorType.soil:     return '%';
    }
  }

  String adviceFor(ReadingStatus status) {
    switch (this) {
      case SensorType.light:
        switch (status) {
          case ReadingStatus.good:     return 'Atmospheric moisture is within ideal range. Transpiration rates are healthy.';
          case ReadingStatus.low:      return 'Consider moving closer to a window or enabling supplemental lighting.';
          case ReadingStatus.critical: return 'Insufficient light. Consider moving plants closer to a light source or enabling supplement arrays.';
        }
      case SensorType.humidity:
        switch (status) {
          case ReadingStatus.good:     return 'Atmospheric moisture is within ideal range. Transpiration rates are healthy.';
          case ReadingStatus.low:      return 'Mist leaves or use a humidity tray to raise moisture levels.';
          case ReadingStatus.critical: return 'Very dry air. Risk of leaf curl and dehydration stress.';
        }
      case SensorType.soil:
        switch (status) {
          case ReadingStatus.good:     return 'Soil hydration levels are stable. Root zone water potential is currently balanced.';
          case ReadingStatus.low:      return 'Water soon — soil moisture is dropping below optimal levels.';
          case ReadingStatus.critical: return 'Soil is critically dry. Irrigate immediately to prevent root damage.';
        }
    }
  }

  static SensorType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'light':    return SensorType.light;
      case 'humidity': return SensorType.humidity;
      case 'soil':     return SensorType.soil;
      default: throw ArgumentError('Unknown sensor: $value');
    }
  }
}

enum ReadingStatus {
  good,
  low,
  critical;

  String get label {
    switch (this) {
      case ReadingStatus.good:     return 'Optimal';
      case ReadingStatus.low:      return 'Low';
      case ReadingStatus.critical: return 'Critical';
    }
  }

  // For soil sensor the label is "Healthy" at good
  String labelFor(SensorType sensor) {
    if (this == ReadingStatus.good && sensor == SensorType.soil) return 'Healthy';
    return label;
  }

  Color get bright {
    switch (this) {
      case ReadingStatus.good:     return AppTheme.goodColor;
      case ReadingStatus.low:      return AppTheme.lowColor;
      case ReadingStatus.critical: return AppTheme.critColor;
    }
  }

  Color get dim => bright; // same in light theme

  Color get container {
    switch (this) {
      case ReadingStatus.good:     return AppTheme.goodContainer;
      case ReadingStatus.low:      return AppTheme.lowContainer;
      case ReadingStatus.critical: return AppTheme.critContainer;
    }
  }

  Color get onContainer {
    switch (this) {
      case ReadingStatus.good:     return AppTheme.goodOnContainer;
      case ReadingStatus.low:      return AppTheme.lowColor;
      case ReadingStatus.critical: return AppTheme.critOnContainer;
    }
  }

  // Icon shown in the advice banner
  IconData get adviceIcon {
    switch (this) {
      case ReadingStatus.good:     return Icons.check_circle_outline_rounded;
      case ReadingStatus.low:      return Icons.info_outline_rounded;
      case ReadingStatus.critical: return Icons.info_outline_rounded;
    }
  }

  static ReadingStatus fromPercentage(int pct) {
    if (pct <= 30) return ReadingStatus.critical;
    if (pct <= 60) return ReadingStatus.low;
    return ReadingStatus.good;
  }
}

class SensorReading {
  final SensorType sensor;
  final int percentage;
  final DateTime createdAt;

  const SensorReading({
    required this.sensor,
    required this.percentage,
    required this.createdAt,
  });

  ReadingStatus get status => ReadingStatus.fromPercentage(percentage);

  factory SensorReading.fromMap(Map<String, dynamic> map) {
    final double raw = (map['reading'] as num).toDouble();
    return SensorReading(
      sensor: SensorType.fromString(map['sensor'] as String),
      percentage: raw.round().clamp(0, 100),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
