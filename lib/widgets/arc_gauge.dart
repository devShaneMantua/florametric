import 'dart:math';
import 'package:flutter/material.dart';

class _ArcGaugePainter extends CustomPainter {
  final double value; // 0.0 – 1.0
  final Color trackColor;
  final Color fillColor;
  final double strokeWidth;

  const _ArcGaugePainter({
    required this.value,
    required this.trackColor,
    required this.fillColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (min(size.width, size.height) / 2) - strokeWidth / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      -pi / 2, // start at 12 o'clock
      2 * pi,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    // Fill arc
    final sweep = 2 * pi * value.clamp(0.0, 1.0);
    if (sweep > 0) {
      canvas.drawArc(
        rect,
        -pi / 2,
        sweep,
        false,
        Paint()
          ..color = fillColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcGaugePainter old) =>
      old.value != value || old.fillColor != fillColor;
}

/// Animated gauge widget. Wrap in a SizedBox to control size.
class AnimatedArcGauge extends StatefulWidget {
  final double value; // 0.0 – 1.0
  final Color fillColor;
  final Color trackColor;
  final double size;
  final double strokeWidth;
  final Widget? child;

  const AnimatedArcGauge({
    super.key,
    required this.value,
    required this.fillColor,
    required this.trackColor,
    this.size = 128,
    this.strokeWidth = 8,
    this.child,
  });

  @override
  State<AnimatedArcGauge> createState() => _AnimatedArcGaugeState();
}

class _AnimatedArcGaugeState extends State<AnimatedArcGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  double _prev = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _anim = Tween<double>(begin: 0, end: widget.value)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
    _prev = widget.value;
  }

  @override
  void didUpdateWidget(AnimatedArcGauge old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _anim = Tween<double>(begin: _prev, end: widget.value)
          .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
      _ctrl.forward(from: 0);
      _prev = widget.value;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _anim,
        builder: (_, __) => SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _ArcGaugePainter(
              value: _anim.value,
              trackColor: widget.trackColor,
              fillColor: widget.fillColor,
              strokeWidth: widget.strokeWidth,
            ),
            child: widget.child,
          ),
        ),
      );
}
