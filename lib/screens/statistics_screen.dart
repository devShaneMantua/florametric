import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/plant_profiles.dart';
import '../models/sensor_reading.dart';
import '../services/monitor_profile_service.dart';
import '../services/profile_threshold_mapper.dart';
import '../services/supabase_service.dart';
import '../theme.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  bool _loading = true;
  String? _error;
  Map<SensorType, DailySensorStats>? _data;
  PlantProfileSelection _monitorProfile = PlantProfiles.defaultOption();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final profile = await MonitorProfileService.load();
      final data = await WeeklyStatsService.fetchWeeklyStats();
      if (mounted) {
        setState(() {
          _monitorProfile = profile;
          _data = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load statistics: $e';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: AppTheme.critColor)))
              : (_data == null)
                  ? const Center(
                      child: Text(
                        'No statistics data.',
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    )
                  : LayoutBuilder(builder: (context, constraints) {
                      final data = _data;
                      if (data == null) {
                        return const Center(
                          child: Text(
                            'No statistics data.',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        );
                      }

                      final isDesktop = constraints.maxWidth >= 700;
                      return isDesktop
                          ? _DesktopStats(data: data, profile: _monitorProfile)
                          : _MobileStats(data: data, profile: _monitorProfile);
                    }),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Mobile layout

class _MobileStats extends StatelessWidget {
  final Map<SensorType, DailySensorStats> data;
  final PlantProfileSelection profile;

  const _MobileStats({required this.data, required this.profile});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 52, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.local_florist_rounded,
                        color: AppTheme.primary, size: 20),
                    const SizedBox(width: 6),
                    const Text(
                      'FLORAMETRIC',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                        letterSpacing: 0.08,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Statistics',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.8,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Your plant's health over the last 7 days.",
                  style: TextStyle(fontSize: 14, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          for (final sensor in SensorType.values)
            if (data[sensor] != null)
              _StatCard(
                sensor: sensor,
                stats: data[sensor]!,
                profile: profile,
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Desktop layout

class _DesktopStats extends StatelessWidget {
  final Map<SensorType, DailySensorStats> data;
  final PlantProfileSelection profile;

  const _DesktopStats({required this.data, required this.profile});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 32),
                const Text(
                  'Statistics',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Your plant's health over the last 7 days.",
                  style: TextStyle(fontSize: 14, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 24),
                // 2x2 grid so cards don't feel cramped.
                LayoutBuilder(builder: (context, constraints) {
                  final sensors = SensorType.values.where((s) => data[s] != null).toList();
                  final top = sensors.take(2).toList();
                  final bottom = sensors.skip(2).take(2).toList();

                  Widget rowFor(List<SensorType> rowSensors) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: rowSensors.asMap().entries.map((entry) {
                        final i = entry.key;
                        final s = entry.value;
                        final isFirst = i == 0;
                        final isLast = i == rowSensors.length - 1;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: isFirst ? 0 : 12,
                              right: isLast ? 0 : 12,
                            ),
                            child: _StatCard(
                              sensor: s,
                              stats: data[s]!,
                              profile: profile,
                              margin: EdgeInsets.zero,
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  }

                  return Column(
                    children: [
                      if (top.isNotEmpty) rowFor(top),
                      if (bottom.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        rowFor(bottom),
                      ],
                    ],
                  );
                }),
                const SizedBox(height: 48),
                Center(
                  child: Text(
                    '© 2026 FloraMetric',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted.withOpacity(0.6),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Single sensor stat card

class _StatCard extends StatelessWidget {
  final SensorType sensor;
  final DailySensorStats stats;
  final PlantProfileSelection profile;
  final EdgeInsets margin;

  const _StatCard({
    required this.sensor,
    required this.stats,
    required this.profile,
    required this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: AppTheme.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border.withOpacity(0.4)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.goodContainer.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: Icon(sensor.icon, size: 20, color: AppTheme.primary),
              ),
              const SizedBox(width: 12),
              Text(
                _sensorTitle(sensor),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Bar chart
          SizedBox(
            height: 120,
            child: _SensorBarChart(
              sensor: sensor,
              profile: profile,
              dailyAvgs: stats.dailyAvgs,
            ),
          ),
          const SizedBox(height: 4),

          // Day labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .map((d) => SizedBox(
                      width: 28,
                      child: Text(
                        d,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ))
                .toList(),
          ),

          Divider(color: AppTheme.border.withOpacity(0.5), height: 24),

          // Min / Max / Avg
          Row(
            children: [
              _StatCell(label: 'MIN', value: _formatStat(stats.min)),
              _StatCell(label: 'MAX', value: _formatStat(stats.max)),
              _StatCell(
                  label: 'AVG',
                  value: _formatStat(stats.avg),
                  highlight: true),
            ],
          ),
        ],
      ),
    );
  }

  String _sensorTitle(SensorType s) {
    switch (s) {
      case SensorType.light:       return 'Light Intensity';
      case SensorType.humidity:    return 'Air Humidity';
      case SensorType.soil:        return 'Soil Moisture';
      case SensorType.temperature: return 'Air Temperature';
    }
  }

  String _formatStat(double v) {
    if (sensor == SensorType.temperature) {
      return v % 1 == 0 ? '${v.round()}°C' : '${v.toStringAsFixed(1)}°C';
    }
    return '${v.round()}%';
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _StatCell({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMuted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: highlight ? AppTheme.primary : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Bar chart widget

class _SensorBarChart extends StatelessWidget {
  final SensorType sensor;
  final PlantProfileSelection profile;
  final List<double?> dailyAvgs;

  const _SensorBarChart({
    required this.sensor,
    required this.profile,
    required this.dailyAvgs,
  });

  @override
  Widget build(BuildContext context) {
    final hasAny = dailyAvgs.any((v) => v != null);

    if (!hasAny) {
      return Center(
        child: Text(
          'No data available',
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textMuted.withOpacity(0.6),
          ),
        ),
      );
    }

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 100,
        minY: 0,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppTheme.primary.withOpacity(0.9),
            tooltipPadding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                '${rod.toY.round()}%',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),
        titlesData: const FlTitlesData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 25,
          getDrawingHorizontalLine: (value) => FlLine(
            color: AppTheme.border.withOpacity(0.3),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(7, (i) {
          final val = dailyAvgs[i];
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: val ?? 0,
                width: 14,
                borderRadius: BorderRadius.circular(4),
                color: val != null
                    ? _barColor(val, sensor, profile)
                    : AppTheme.containerHigh,
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: 100,
                  color: AppTheme.containerHigh,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Color _barColor(double val, SensorType sensor, PlantProfileSelection profile) {
    final reading = SensorReading(
      sensor: sensor,
      value: val,
      createdAt: DateTime.now(),
    );
    final status = ProfileThresholdMapper.statusFor(
      profile: profile,
      reading: reading,
    );
    return switch (status) {
      ReadingStatus.critical => AppTheme.critColor.withOpacity(0.8),
      ReadingStatus.low => AppTheme.lowColor.withOpacity(0.8),
      ReadingStatus.high => AppTheme.lowColor.withOpacity(0.8),
      ReadingStatus.good => AppTheme.primary.withOpacity(0.85),
    };
  }
}
