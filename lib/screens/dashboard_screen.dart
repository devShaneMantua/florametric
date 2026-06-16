import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sensor_reading.dart';
import '../services/supabase_service.dart';
import '../theme.dart';
import '../widgets/sensor_card.dart';
import '../widgets/monitor_header.dart';
import '../services/profile_threshold_mapper.dart';
import '../models/plant_profiles.dart';
// Monitor profile selection now lives in Plant Profile page.
// Monitor tab reads the persisted selection via MonitorProfileService.
import '../services/monitor_profile_service.dart';
import '../services/monitor_rules_engine.dart';
import '../services/monitor_state_tracker.dart';
import 'history_screen.dart';

const double _kDesktopBreakpoint = 700;

class DashboardScreen extends StatefulWidget {
  final void Function(ReadingStatus?)? onStatusChanged;
  const DashboardScreen({super.key, this.onStatusChanged});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  String? _error;

  PlantProfileSelection _monitorProfile = PlantProfiles.defaultOption();
  MonitorDurations _durationsToday = const MonitorDurations(
    highLight: Duration.zero,
    wet: Duration.zero,
    moist: Duration.zero,
    dry: Duration.zero,
  );
  List<MonitorRecommendation> _recommendations = const [];

  final Map<SensorType, SensorReading?> _readings = {
    for (final s in SensorType.values) s: null,
  };

  RealtimeChannel? _channel;



  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  ReadingStatus _statusFor(SensorReading reading) {
    // Monitor tab status is driven by the selected monitor profile.
    return ProfileThresholdMapper.statusFor(
      profile: _monitorProfile,
      reading: reading,
    );
  }

  @override
  void dispose() {
    if (_channel != null) SupabaseService.unsubscribe(_channel!);
    super.dispose();
  }

  void _notifyStatus() {
    final statuses = _readings.values
        .where((r) => r != null)
        .map((r) => r!.status)
        .toList();
    if (statuses.isEmpty) {
      widget.onStatusChanged?.call(null);
      return;
    }
    ReadingStatus overall;
    if (statuses.any((s) => s == ReadingStatus.critical)) {
      overall = ReadingStatus.critical;
    } else if (statuses.any((s) => s == ReadingStatus.low)) {
      overall = ReadingStatus.low;
    } else {
      overall = ReadingStatus.good;
    }
    widget.onStatusChanged?.call(overall);
  }

  Future<void> _loadInitialData() async {
    try {
      final monitorProfile = await MonitorProfileService.load();
      final data = await SupabaseService.fetchAllLatest();

      // Update tracker from current readings (best-effort).
      final now = DateTime.now();
      await MonitorStateTracker.update(
        lightPct: data[SensorType.light]?.percentage,
        soilPct: data[SensorType.soil]?.percentage,
        now: now,
        profile: monitorProfile,
      );
      final durations = await MonitorStateTracker.readToday();
      final recs = MonitorRulesEngine.recommend(
        profile: monitorProfile,
        durationsToday: durations,
      );

      if (mounted) {
        setState(() {
          _monitorProfile = monitorProfile;
          _durationsToday = durations;
          _recommendations = recs;

          // Merge in whatever sensors exist in the backend.
          for (final s in SensorType.values) {
            _readings[s] = data[s];
          }
          _loading = false;
        });
        _notifyStatus();
      }
    } catch (e) {
      // Show the actual error so we can diagnose schema/network issues.
      if (mounted) {
        setState(() {
          _error = 'Failed to load sensor data: $e';
          _loading = false;
        });
      }
    }

    _channel = SupabaseService.subscribeToInserts(
      onInsert: (newReading) async {
        // Debug: prove whether events are arriving.
        // ignore: avoid_print
        print('RT ${newReading.sensor.name} = ${newReading.value} (${newReading.percentage})');
        // On new reading, update local accumulators and recommendations.
        try {
          final now = DateTime.now();

          final lightPct = newReading.sensor == SensorType.light
              ? newReading.percentage
              : _readings[SensorType.light]?.percentage;
          final soilPct = newReading.sensor == SensorType.soil
              ? newReading.percentage
              : _readings[SensorType.soil]?.percentage;

          await MonitorStateTracker.update(
            lightPct: lightPct,
            soilPct: soilPct,
            now: now,
            profile: _monitorProfile,
          );
          final durations = await MonitorStateTracker.readToday();
          final recs = MonitorRulesEngine.recommend(
            profile: _monitorProfile,
            durationsToday: durations,
          );

          if (mounted) {
            setState(() {
              _readings[newReading.sensor] = newReading;
              _durationsToday = durations;
              _recommendations = recs;
            });
            _notifyStatus();
          }
        } catch (e) {
          if (mounted) {
            setState(() {
              _readings[newReading.sensor] = newReading;

            });
            _notifyStatus();
          }
        }
      },
      onStatus: (status, error) {
        // No-op (web debugging removed)
      },
    );
  }



  void _navigateTo(SensorType sensor) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => HistoryScreen(sensor: sensor)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _error != null
              ? Center(
                  child: Text(_error!,
                      style: const TextStyle(color: AppTheme.critColor)))
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop =
                        constraints.maxWidth >= _kDesktopBreakpoint;
                    return isDesktop
                                                                ? _DesktopLayout(
                                                                    readings: _readings,
                                                                    onTap: _navigateTo,
                                                                    statusResolver: _statusFor,
                                                                    headerExtra: MonitorHeaderExtra(
                                                                                                                                          durations: _durationsToday,
                                                                                                                                          recommendations: _recommendations,
                                                                                                                                          pillColor: (key) {
                                                                                                                                            final good = AppTheme.goodColor;
                                                                                                                                            final warn = AppTheme.lowColor;
                                                                                                                                            final bad = AppTheme.critColor;

                                                                                                                                            // Light duration expectation (high intensity exposure)
                                                                                                                                            // Derived from the ideal light % range for the selected profile.
                                                                                                                                            final ideal = ProfileThresholdMapper.idealFor(_monitorProfile);
                                                                                                                                            final expectedHighLight = ideal.lightPct.max >= 60
                                                                                                                                                ? const Duration(hours: 4)
                                                                                                                                                : const Duration(hours: 1);
                                                                                                                                            final tooMuchHighLight = ideal.lightPct.max >= 60
                                                                                                                                                ? const Duration(hours: 7)
                                                                                                                                                : const Duration(hours: 2);

                                                                                                                                            if (key == 'highLight') {
                                                                                                                                              final v = _durationsToday.highLight;
                                                                                                                                              if (v < expectedHighLight) return warn;
                                                                                                                                              if (v > tooMuchHighLight) return bad;
                                                                                                                                              return good;
                                                                                                                                            }

                                                                                                                                            // Moisture: if ideal soil is "dry" (low % range),
                                                                                                                                            // prolonged wet is bad. If ideal soil is "moist" (high %),
                                                                                                                                            // prolonged dry is bad.
                                                                                                                                            final soilIdealMid = (ideal.soilPct.min + ideal.soilPct.max) / 2;
                                                                                                                                            final prefersMoist = soilIdealMid >= 45;

                                                                                                                                            if (key == 'dry') {
                                                                                                                                              final v = _durationsToday.dry;
                                                                                                                                              if (prefersMoist && v > const Duration(hours: 2)) return bad;
                                                                                                                                              if (prefersMoist && v > const Duration(minutes: 30)) return warn;
                                                                                                                                              return good;
                                                                                                                                            }

                                                                                                                                            if (key == 'wet') {
                                                                                                                                              final v = _durationsToday.wet;
                                                                                                                                              if (!prefersMoist && v > const Duration(hours: 2)) return bad;
                                                                                                                                              if (!prefersMoist && v > const Duration(minutes: 30)) return warn;
                                                                                                                                              return good;
                                                                                                                                            }

                                                                                                                                            if (key == 'moist') {
                                                                                                                                              return good;
                                                                                                                                            }

                                                                                                                                            return AppTheme.textMuted;
                                                                                                                                          },
                                                                                                                                        ),
                                              )
                                            : _MobileLayout(
                                                                        readings: _readings,
                                                                        onTap: _navigateTo,
                                                                        statusResolver: _statusFor,
                                                                        headerExtra: MonitorHeaderExtra(
                                                                          durations: _durationsToday,
                                                                          recommendations: _recommendations,
                                                                          pillColor: (key) {
                                                                            final good = AppTheme.goodColor;
                                                                            final warn = AppTheme.lowColor;
                                                                            final bad = AppTheme.critColor;

                                                                            final ideal = ProfileThresholdMapper.idealFor(_monitorProfile);
                                                                            final expectedHighLight = ideal.lightPct.max >= 60
                                                                                ? const Duration(hours: 4)
                                                                                : const Duration(hours: 1);
                                                                            final tooMuchHighLight = ideal.lightPct.max >= 60
                                                                                ? const Duration(hours: 7)
                                                                                : const Duration(hours: 2);

                                                                            if (key == 'highLight') {
                                                                              final v = _durationsToday.highLight;
                                                                              if (v < expectedHighLight) return warn;
                                                                              if (v > tooMuchHighLight) return bad;
                                                                              return good;
                                                                            }

                                                                            final soilIdealMid = (ideal.soilPct.min + ideal.soilPct.max) / 2;
                                                                            final prefersMoist = soilIdealMid >= 45;

                                                                            if (key == 'dry') {
                                                                              final v = _durationsToday.dry;
                                                                              if (prefersMoist && v > const Duration(hours: 2)) return bad;
                                                                              if (prefersMoist && v > const Duration(minutes: 30)) return warn;
                                                                              return good;
                                                                            }

                                                                            if (key == 'wet') {
                                                                              final v = _durationsToday.wet;
                                                                              if (!prefersMoist && v > const Duration(hours: 2)) return bad;
                                                                              if (!prefersMoist && v > const Duration(minutes: 30)) return warn;
                                                                              return good;
                                                                            }

                                                                            if (key == 'moist') return good;
                                                                            return AppTheme.textMuted;
                                                                          },
                                                                        ),
                                              );
                  },
                ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Mobile layout

class _MobileLayout extends StatelessWidget {
  final Map<SensorType, SensorReading?> readings;
  final void Function(SensorType) onTap;
  final ReadingStatus Function(SensorReading reading) statusResolver;
  final Widget headerExtra;

  const _MobileLayout({
    required this.readings,
    required this.onTap,
    required this.statusResolver,
    required this.headerExtra,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 52, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FloraMetric eyebrow
                Row(
                  children: [
                    Icon(Icons.local_florist_rounded,
                        color: AppTheme.primary, size: 20),
                    const SizedBox(width: 6),
                    Text(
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
                  'Plant Monitoring',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.8,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                headerExtra,
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Cards
          ...SensorType.values.map((s) => MobileSensorCard(
                sensor: s,
                reading: readings[s],
                onTap: () => onTap(s),
                statusResolver: (r) => statusResolver(r),
              )),

          const SizedBox(height: 80), // space for FAB
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Website layout

class _DesktopLayout extends StatelessWidget {
  final Map<SensorType, SensorReading?> readings;
  final void Function(SensorType) onTap;
  final ReadingStatus Function(SensorReading reading) statusResolver;
  final Widget headerExtra;

  const _DesktopLayout({
    required this.readings,
    required this.onTap,
    required this.statusResolver,
    required this.headerExtra,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top nav bar
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 24, 32, 0),
                child: Row(
                  children: [
                    // Logo
                    Row(
                      children: [
                        Text(
                          'FloraMetric',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Container(
                          margin:
                              const EdgeInsets.symmetric(horizontal: 16),
                          width: 1,
                          height: 22,
                          color: AppTheme.border,
                        ),
                        const Text(
                          'Plant Monitoring',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w400,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 2),
              Divider(color: AppTheme.border.withOpacity(0.5), height: 1,
                  indent: 32, endIndent: 32),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: headerExtra,
              ),
              const SizedBox(height: 20),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: SensorType.values.map((s) {
                    final i = SensorType.values.indexOf(s);
                    final isFirst = i == 0;
                    final isLast = i == SensorType.values.length - 1;
                    return Expanded(
                      child: Padding(
                        // Wider layout for 4 cards: slightly smaller gutters.
                        padding: EdgeInsets.only(
                          left: isFirst ? 0 : 8,
                          right: isLast ? 0 : 8,
                        ),
                        child: DesktopSensorCard(
                          sensor: s,
                          reading: readings[s],
                          onTap: () => onTap(s),
                          statusResolver: (r) => statusResolver(r),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              // Footer
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    '© 2026 FloraMetric',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted.withOpacity(0.6),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
