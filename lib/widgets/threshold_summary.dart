import 'package:flutter/material.dart';

import '../models/plant_profile.dart';
import '../models/sensor_reading.dart';
import '../theme.dart';

class ThresholdSummary extends StatelessWidget {
  final PlantProfile profile;

  const ThresholdSummary({
    super.key,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    final t = profile.thresholds;

    Widget pctRow(String label, SensorType s) {
      final th = t[s]!;
      return _Row(
        icon: s.icon,
        label: label,
        value: 'Good > ${th.lowMax}% · Low ≤ ${th.lowMax}% · Critical ≤ ${th.criticalMax}%',
      );
    }

    Widget tempRow() {
      final th = t[SensorType.temperature]!;
      final low = (th.tempLowC ?? 18).toStringAsFixed(0);
      final high = (th.tempHighC ?? 30).toStringAsFixed(0);
      final critLow = (th.tempCriticalLowC ?? 10).toStringAsFixed(0);
      final critHigh = (th.tempCriticalHighC ?? 35).toStringAsFixed(0);
      return _Row(
        icon: SensorType.temperature.icon,
        label: 'Temperature',
        value: 'Good $low–$high°C · Low outside · Critical < $critLow°C or > $critHigh°C',
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.containerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border.withOpacity(0.35)),
      ),
      child: Column(
        children: [
          pctRow('Light', SensorType.light),
          const SizedBox(height: 10),
          pctRow('Humidity', SensorType.humidity),
          const SizedBox(height: 10),
          pctRow('Soil moisture', SensorType.soil),
          const SizedBox(height: 10),
          tempRow(),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _Row({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppTheme.panel,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border.withOpacity(0.35)),
          ),
          child: Icon(icon, size: 18, color: AppTheme.textMuted),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
