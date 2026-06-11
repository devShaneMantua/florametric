import 'package:flutter/material.dart';
import '../models/sensor_reading.dart';
import '../services/supabase_service.dart';
import '../theme.dart';
import '../widgets/arc_gauge.dart';

class HistoryScreen extends StatefulWidget {
  final SensorType sensor;
  const HistoryScreen({super.key, required this.sensor});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _loading = true;
  List<SensorReading> _history = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final data = await SupabaseService.fetchHistory(widget.sensor);
      if (mounted) setState(() { _history = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = 'Failed to load history.'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sensor = widget.sensor;
    final latest = _history.isNotEmpty ? _history.first : null;
    final fillColor = latest?.status.bright ?? AppTheme.primary;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: CustomScrollView(
        slivers: [
          // App bar
          SliverAppBar(
            backgroundColor: AppTheme.bg,
            pinned: true,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded,
                  color: AppTheme.textPrimary, size: 18),
              onPressed: () => Navigator.pop(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sensor.displayName.toUpperCase(),
                  style: TextStyle(
                    color: AppTheme.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.08,
                  ),
                ),
                const Text(
                  'History',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(
                  height: 1, color: AppTheme.border.withOpacity(0.5)),
            ),
          ),

          // Hero latest card
          if (!_loading && _error == null && latest != null)
            SliverToBoxAdapter(
              child: _HeroCard(sensor: sensor, reading: latest),
            ),

          // Section header
          if (!_loading && _error == null)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  'RECENT READINGS',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.08,
                  ),
                ),
              ),
            ),

          // Body
          SliverToBoxAdapter(child: _buildBody(sensor)),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _buildBody(SensorType sensor) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(
            child: CircularProgressIndicator(color: AppTheme.primary)),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(_error!,
              style: const TextStyle(color: AppTheme.critColor)),
        ),
      );
    }
    if (_history.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(48),
          child: Text('No history available',
              style: TextStyle(color: AppTheme.textMuted)),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppTheme.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border.withOpacity(0.4)),
      ),
      child: Column(
        children: [
          for (int i = 0; i < _history.length; i++) ...[
            _HistoryRow(reading: _history[i], index: i, sensor: sensor),
            if (i < _history.length - 1)
              Divider(height: 1, indent: 16, endIndent: 16,
                  color: AppTheme.border.withOpacity(0.4)),
          ],
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final SensorType sensor;
  final SensorReading reading;
  const _HeroCard({required this.sensor, required this.reading});

  @override
  Widget build(BuildContext context) {
    final fillColor = reading.status.bright;
    final badgeBg = reading.status.container;
    final badgeFg = reading.status.onContainer;
    final badgeLabel = reading.status.labelFor(sensor);

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color: fillColor.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          AnimatedArcGauge(
            value: reading.percentage / 100.0,
            fillColor: fillColor,
            trackColor: AppTheme.containerHigh,
            size: 110,
            strokeWidth: 8,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${reading.percentage}',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: fillColor,
                      height: 1,
                      letterSpacing: -1,
                    ),
                  ),
                  Text(
                    sensor.unit,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMuted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Latest reading',
                    style: TextStyle(
                        color: AppTheme.textMuted, fontSize: 11)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(badgeLabel,
                      style: TextStyle(
                          color: badgeFg,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 10),
                Text(
                  sensor.adviceFor(reading.status),
                  style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                      height: 1.5),
                ),
                const SizedBox(height: 8),
                Text(
                  _fmt(reading.createdAt),
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime dt) {
    final d = dt.toLocal();
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = d.hour > 12 ? d.hour - 12 : (d.hour == 0 ? 12 : d.hour);
    final ap = d.hour >= 12 ? 'PM' : 'AM';
    final m = d.minute.toString().padLeft(2, '0');
    return '${months[d.month-1]} ${d.day}, ${d.year} · $h:$m $ap';
  }
}

class _HistoryRow extends StatelessWidget {
  final SensorReading reading;
  final SensorType sensor;
  final int index;
  const _HistoryRow(
      {required this.reading, required this.sensor, required this.index});

  @override
  Widget build(BuildContext context) {
    final fillColor = reading.status.bright;
    final badgeBg = reading.status.container;
    final badgeFg = reading.status.onContainer;
    final badgeLabel = reading.status.labelFor(sensor);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Index
          SizedBox(
            width: 24,
            child: Text('${index + 1}',
                style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500)),
          ),

          // Mini arc (small indicator)
          SizedBox(
            width: 36,
            height: 36,
            child: AnimatedArcGauge(
              value: reading.percentage / 100.0,
              fillColor: fillColor,
              trackColor: AppTheme.containerHigh,
              size: 36,
              strokeWidth: 3,
              child: Center(
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: fillColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Value & badge
          Expanded(
            child: Row(
              children: [
                Text(
                  '${reading.percentage}%',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(badgeLabel,
                      style: TextStyle(
                          color: badgeFg,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),

          // Timestamp
          Text(
            _fmt(reading.createdAt),
            style: const TextStyle(
                color: AppTheme.textMuted, fontSize: 11),
            textAlign: TextAlign.right,
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime dt) {
    final d = dt.toLocal();
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = d.hour > 12 ? d.hour - 12 : (d.hour == 0 ? 12 : d.hour);
    final ap = d.hour >= 12 ? 'PM' : 'AM';
    final m = d.minute.toString().padLeft(2, '0');
    return '${months[d.month-1]} ${d.day}\n$h:$m $ap';
  }
}
