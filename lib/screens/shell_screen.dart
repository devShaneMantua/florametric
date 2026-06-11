import 'package:flutter/material.dart';
import '../theme.dart';
import '../models/sensor_reading.dart';
import 'dashboard_screen.dart';
import 'statistics_screen.dart';
import 'plant_profile_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _currentIndex = 0;
  ReadingStatus? _overallStatus;

  void _onStatusChanged(ReadingStatus? status) {
    if (mounted) setState(() => _overallStatus = status);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(onStatusChanged: _onStatusChanged),
      const StatisticsScreen(),
      PlantProfileScreen(overallStatus: _overallStatus),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final isDesktop = constraints.maxWidth >= 700;

      if (isDesktop) {
        return Scaffold(
          backgroundColor: AppTheme.bg,
          body: Column(
            children: [
              _DesktopTopNav(
                currentIndex: _currentIndex,
                onTap: (i) => setState(() => _currentIndex = i),
              ),
              Expanded(child: screens[_currentIndex]),
            ],
          ),
        );
      }

      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),
        bottomNavigationBar: _FloraBottomNav(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
        ),
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────
// Bottom nav (mobile) — all tabs use pill style when active

class _FloraBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _FloraBottomNav({required this.currentIndex, required this.onTap});

  static const _tabs = [
    (Icons.sensors_rounded, 'Monitor'),
    (Icons.bar_chart_rounded, 'Stats'),
    (Icons.local_florist_rounded, 'Plant'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.panel,
        border: Border(top: BorderSide(color: AppTheme.border.withOpacity(0.4))),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(_tabs.length, (i) {
              final (icon, label) = _tabs[i];
              final active = currentIndex == i;
              return _NavItem(
                icon: icon,
                label: label,
                active: active,
                onTap: () => onTap(i),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (active)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 18, color: Colors.white),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              Icon(icon, size: 22, color: AppTheme.textMuted),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Desktop top nav

class _DesktopTopNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _DesktopTopNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const tabs = [
      (Icons.sensors_rounded, 'Monitor'),
      (Icons.bar_chart_rounded, 'Stats'),
      (Icons.local_florist_rounded, 'Plant'),
    ];

    return Container(
      color: AppTheme.panel,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Row(
              children: [
                Row(
                  children: [
                    Icon(Icons.local_florist_rounded,
                        color: AppTheme.primary, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'FloraMetric',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  width: 1,
                  height: 20,
                  color: AppTheme.border,
                ),
                ...tabs.asMap().entries.map((e) {
                  final i = e.key;
                  final (icon, label) = e.value;
                  final active = currentIndex == i;
                  return _DesktopTab(
                    icon: icon,
                    label: label,
                    active: active,
                    onTap: () => onTap(i),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _DesktopTab({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? AppTheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 18,
                color: active ? AppTheme.primary : AppTheme.textMuted),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color: active ? AppTheme.primary : AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
