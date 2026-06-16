import 'dart:convert';

import 'sensor_reading.dart';

/// Local-only plant profile (single plant).
///
/// Stores per-sensor "healthy" thresholds so status/advice can be tailored
/// to the specific plant.
class PlantProfile {
  final String plantName;

  /// Thresholds per sensor.
  ///
  /// For percentage-based sensors (light/humidity/soil):
  /// - criticalMax: <= criticalMax  -> critical
  /// - lowMax:      <= lowMax       -> low
  /// - otherwise                    -> good
  ///
  /// For temperature (°C):
  /// - critical if < tempCriticalLowC or > tempCriticalHighC
  /// - low if < tempLowC or > tempHighC
  /// - otherwise good
  final Map<SensorType, SensorThresholds> thresholds;

  const PlantProfile({
    required this.plantName,
    required this.thresholds,
  });

  factory PlantProfile.defaults() {
    return PlantProfile(
      plantName: 'My Plant',
      thresholds: {
        SensorType.light: const SensorThresholds.percent(
          criticalMax: 30,
          lowMax: 60,
        ),
        SensorType.humidity: const SensorThresholds.percent(
          criticalMax: 30,
          lowMax: 45,
        ),
        SensorType.soil: const SensorThresholds.percent(
          criticalMax: 25,
          lowMax: 45,
        ),
        SensorType.temperature: const SensorThresholds.temperature(
          tempCriticalLowC: 10,
          tempLowC: 18,
          tempHighC: 30,
          tempCriticalHighC: 35,
        ),
      },
    );
  }

  PlantProfile copyWith({
    String? plantName,
    Map<SensorType, SensorThresholds>? thresholds,
  }) {
    return PlantProfile(
      plantName: plantName ?? this.plantName,
      thresholds: thresholds ?? this.thresholds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'plantName': plantName,
      'thresholds': thresholds.map((k, v) => MapEntry(k.name, v.toJson())),
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory PlantProfile.fromJson(Map<String, dynamic> json) {
    final rawThresholds = (json['thresholds'] as Map?)?.cast<String, dynamic>() ?? {};
    final Map<SensorType, SensorThresholds> parsed = {};

    for (final s in SensorType.values) {
      final v = rawThresholds[s.name];
      if (v is Map) {
        parsed[s] = SensorThresholds.fromJson(v.cast<String, dynamic>());
      }
    }

    // Ensure all sensors have thresholds.
    final defaults = PlantProfile.defaults();
    for (final s in SensorType.values) {
      parsed.putIfAbsent(s, () => defaults.thresholds[s]!);
    }

    return PlantProfile(
      plantName: (json['plantName'] as String?) ?? defaults.plantName,
      thresholds: parsed,
    );
  }

  factory PlantProfile.fromJsonString(String s) {
    return PlantProfile.fromJson(jsonDecode(s) as Map<String, dynamic>);
  }
}

class SensorThresholds {
  final int criticalMax;
  final int lowMax;

  final double? tempCriticalLowC;
  final double? tempLowC;
  final double? tempHighC;
  final double? tempCriticalHighC;

  const SensorThresholds._({
    required this.criticalMax,
    required this.lowMax,
    this.tempCriticalLowC,
    this.tempLowC,
    this.tempHighC,
    this.tempCriticalHighC,
  });

  const SensorThresholds.percent({
    required int criticalMax,
    required int lowMax,
  }) : this._(
          criticalMax: criticalMax,
          lowMax: lowMax,
        );

  const SensorThresholds.temperature({
    required double tempCriticalLowC,
    required double tempLowC,
    required double tempHighC,
    required double tempCriticalHighC,
  }) : this._(
          criticalMax: 30,
          lowMax: 60,
          tempCriticalLowC: tempCriticalLowC,
          tempLowC: tempLowC,
          tempHighC: tempHighC,
          tempCriticalHighC: tempCriticalHighC,
        );

  Map<String, dynamic> toJson() {
    return {
      'criticalMax': criticalMax,
      'lowMax': lowMax,
      'tempCriticalLowC': tempCriticalLowC,
      'tempLowC': tempLowC,
      'tempHighC': tempHighC,
      'tempCriticalHighC': tempCriticalHighC,
    };
  }

  factory SensorThresholds.fromJson(Map<String, dynamic> json) {
    return SensorThresholds._(
      criticalMax: (json['criticalMax'] as num?)?.round() ?? 30,
      lowMax: (json['lowMax'] as num?)?.round() ?? 60,
      tempCriticalLowC: (json['tempCriticalLowC'] as num?)?.toDouble(),
      tempLowC: (json['tempLowC'] as num?)?.toDouble(),
      tempHighC: (json['tempHighC'] as num?)?.toDouble(),
      tempCriticalHighC: (json['tempCriticalHighC'] as num?)?.toDouble(),
    );
  }
}
