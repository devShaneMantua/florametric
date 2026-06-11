import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sensor_reading.dart';
import '../services/supabase_service.dart';
import '../theme.dart';
import '../widgets/sensor_card.dart';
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

  final Map<SensorType, SensorReading?> _readings = {
    SensorType.light:    null,
    SensorType.humidity: null,
    SensorType.soil:     null,
  };

  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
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
      final data = await SupabaseService.fetchAllLatest();
      if (mounted) {
        setState(() {
          _readings[SensorType.light]    = data[SensorType.light];
          _readings[SensorType.humidity] = data[SensorType.humidity];
          _readings[SensorType.soil]     = data[SensorType.soil];
          _loading = false;
        });
        _notifyStatus();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load sensor data.';
          _loading = false;
        });
      }
    }

    _channel = SupabaseService.subscribeToInserts((newReading) {
      if (mounted) {
        setState(() => _readings[newReading.sensor] = newReading);
        _notifyStatus();
      }
    });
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
                            readings: _readings, onTap: _navigateTo)
                        : _MobileLayout(
                            readings: _readings, onTap: _navigateTo);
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

  const _MobileLayout({required this.readings, required this.onTap});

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
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Cards
          ...SensorType.values.map((s) => MobileSensorCard(
                sensor: s,
                reading: readings[s],
                onTap: () => onTap(s),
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

  const _DesktopLayout({required this.readings, required this.onTap});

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
              const SizedBox(height: 32),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: SensorType.values.map((s) {
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: s == SensorType.light ? 0 : 12,
                          right: s == SensorType.soil ? 0 : 12,
                        ),
                        child: DesktopSensorCard(
                          sensor: s,
                          reading: readings[s],
                          onTap: () => onTap(s),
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
