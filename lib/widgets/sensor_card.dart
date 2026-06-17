import 'package:flutter/material.dart';
import '../models/sensor_reading.dart';
import '../theme.dart';
import 'arc_gauge.dart';

class MobileSensorCard extends StatelessWidget {
  final SensorType sensor;
  final SensorReading? reading;
  final VoidCallback onTap;
  final ReadingStatus Function(SensorReading reading)? statusResolver;

  const MobileSensorCard({
    super.key,
    required this.sensor,
    required this.reading,
    required this.onTap,
    this.statusResolver,
  });

  @override
  Widget build(BuildContext context) {
    final hasData = reading != null;
    final pct = hasData ? reading!.percentage : 0;
    final status = hasData
        ? (statusResolver?.call(reading!) ?? reading!.status)
        : null;
    final fillColor = status?.bright ?? AppTheme.containerHigh;
    final trackColor = AppTheme.containerHigh;
    final badgeLabel = hasData ? status!.labelFor(sensor) : '—';
    final badgeBg = status?.container ?? AppTheme.containerLow;
    final badgeFg = status?.onContainer ?? AppTheme.textMuted;
    final advice = hasData ? sensor.adviceFor(status!) : 'Waiting for sensor data…';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              color: fillColor.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  // Icon pill
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: badgeBg.withOpacity(0.35),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(sensor.icon, color: fillColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sensor.displayName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                            height: 1.4,
                          ),
                        ),
                        Text(
                          sensor.subtitle,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppTheme.textMuted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Status badge
                  if (hasData)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: fillColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            badgeLabel,
                            style: TextStyle(
                              color: badgeFg,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.02,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 24),

              // Arc gauge
              Center(
                child: AnimatedArcGauge(
                  value: pct / 100.0,
                  fillColor: fillColor,
                  trackColor: trackColor,
                  size: 128,
                  strokeWidth: 8,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          hasData ? reading!.displayValue : '--',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: hasData ? fillColor : AppTheme.textMuted,
                            height: 1,
                            letterSpacing: -1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sensor.unit,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMuted,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Linear progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  child: Stack(
                    children: [
                      Container(color: trackColor),
                      FractionallySizedBox(
                        widthFactor: pct / 100.0,
                        child: Container(color: fillColor),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Advice banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: badgeBg.withOpacity(hasData ? 0.25 : 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: fillColor.withOpacity(0.08),
                  ),
                ),
                child: Text(
                  advice,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: hasData ? badgeFg : AppTheme.textMuted,
                    height: 1.5,
                  ),
                ),
              ),

              // Last updated
              // if (hasData) ...[
              //   const SizedBox(height: 10),
              //   Row(
              //     mainAxisAlignment: MainAxisAlignment.end,
              //     children: [
              //       Icon(Icons.access_time_rounded,
              //           size: 11, color: AppTheme.textMuted.withOpacity(0.6)),
              //       const SizedBox(width: 4),
              //       Text(
              //         _relativeTime(reading!.createdAt),
              //         style: TextStyle(
              //           fontSize: 11,
              //           color: AppTheme.textMuted.withOpacity(0.7),
              //         ),
              //       ),
              //     ],
              //   ),
              // ],
            ],
          ),
        ),
      ),
    );
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().toUtc().difference(dt.toUtc());
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    final d = dt.toLocal();
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = d.hour > 12 ? d.hour - 12 : (d.hour == 0 ? 12 : d.hour);
    final ap = d.hour >= 12 ? 'PM' : 'AM';
    final m = d.minute.toString().padLeft(2, '0');
    return '${months[d.month-1]} ${d.day} · $h:$m $ap';
  }
}

/// Desktop sensor card
class DesktopSensorCard extends StatelessWidget {
  final SensorType sensor;
  final SensorReading? reading;
  final VoidCallback onTap;
  final ReadingStatus Function(SensorReading reading)? statusResolver;

  const DesktopSensorCard({
    super.key,
    required this.sensor,
    required this.reading,
    required this.onTap,
    this.statusResolver,
  });

  @override
  Widget build(BuildContext context) {
    final hasData = reading != null;
    final pct = hasData ? reading!.percentage : 0;
    final status = hasData
        ? (statusResolver?.call(reading!) ?? reading!.status)
        : null;
    final fillColor = status?.bright ?? AppTheme.containerHigh;
    final trackColor = AppTheme.containerHigh;
    final badgeLabel = hasData ? status!.labelFor(sensor) : '—';
    final badgeBg = status?.container ?? AppTheme.containerLow;
    final badgeFg = status?.onContainer ?? AppTheme.textMuted;
    final advice = hasData ? sensor.adviceFor(status!) : 'Waiting for sensor data…';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              color: fillColor.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: label + status badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sensor.desktopLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMuted,
                      letterSpacing: 0.08,
                    ),
                  ),
                  if (hasData)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          color: badgeFg,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.05,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 6),

              // Large metric value
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    hasData ? reading!.displayValue : '--',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: hasData ? fillColor : AppTheme.textMuted,
                      letterSpacing: -1.5,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    sensor.unit,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Arc gauge
              Center(
                child: AnimatedArcGauge(
                  value: pct / 100.0,
                  fillColor: fillColor,
                  trackColor: trackColor,
                  size: 128,
                  strokeWidth: 8,
                  child: Center(
                    child: Icon(sensor.icon, color: fillColor, size: 28),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Advice banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: badgeBg.withOpacity(hasData ? 0.3 : 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: fillColor.withOpacity(0.08)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      status?.adviceIcon ?? Icons.info_outline_rounded,
                      size: 18,
                      color: hasData ? fillColor : AppTheme.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        advice,
                        style: TextStyle(
                          fontSize: 14,
                          color: hasData ? badgeFg : AppTheme.textMuted,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // if (hasData) ...[
              //   const SizedBox(height: 12),
              //   Row(
              //     mainAxisAlignment: MainAxisAlignment.end,
              //     children: [
              //       Icon(Icons.access_time_rounded,
              //           size: 11, color: AppTheme.textMuted.withOpacity(0.5)),
              //       const SizedBox(width: 4),
              //       Text(
              //         _relativeTime(reading!.createdAt),
              //         style: TextStyle(
              //           fontSize: 11,
              //           color: AppTheme.textMuted.withOpacity(0.6),
              //         ),
              //       ),
              //     ],
              //   ),
              // ],
            ],
          ),
        ),
      ),
    );
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().toUtc().difference(dt.toUtc());
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    final d = dt.toLocal();
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = d.hour > 12 ? d.hour - 12 : (d.hour == 0 ? 12 : d.hour);
    final ap = d.hour >= 12 ? 'PM' : 'AM';
    final m = d.minute.toString().padLeft(2, '0');
    return '${months[d.month-1]} ${d.day} · $h:$m $ap';
  }
}
