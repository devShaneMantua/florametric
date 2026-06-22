import 'package:flutter/material.dart';

import '../services/monitor_rules_engine.dart';
import '../theme.dart';

class MonitorHeaderExtra extends StatelessWidget {
  final MonitorDurations durations;
  final List<MonitorRecommendation> recommendations;

  final Color Function(String pillKey) pillColor;

  const MonitorHeaderExtra({
    super.key,
    required this.durations,
    required this.recommendations,
    required this.pillColor,
  });

  Color _levelColor(MonitorRecommendationLevel level) {
    return switch (level) {
      MonitorRecommendationLevel.good => AppTheme.goodColor,
      MonitorRecommendationLevel.info => AppTheme.primary,
      MonitorRecommendationLevel.warning => AppTheme.critColor,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // Summary row
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _Pill(
              label: 'High light ${_fmt(durations.highLight)}',
              dotColor: pillColor('highLight'),
            ),
            _Pill(
              label: 'Wet ${_fmt(durations.wet)}',
              dotColor: pillColor('wet'),
            ),
            _Pill(
              label: 'Moist ${_fmt(durations.moist)}',
              dotColor: pillColor('moist'),
            ),
            _Pill(
              label: 'Dry ${_fmt(durations.dry)}',
              dotColor: pillColor('dry'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Recommendations
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.panel,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border.withOpacity(0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Recommendations',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textMuted,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 10),
              ...recommendations.take(3).map((r) {
                final c = _levelColor(r.level);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(top: 4),
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              r.message,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  static String _fmt(Duration d) {
    if (d == Duration.zero) return '—';
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h <= 0) return '${d.inMinutes}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color dotColor;

  const _Pill({
    required this.label,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.containerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.border.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}