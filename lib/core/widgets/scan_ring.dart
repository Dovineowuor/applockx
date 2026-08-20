import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// AppLockX's signature motion element: a slow-rotating scan arc, evoking
/// an active security sweep. Used once, on the dashboard's central risk
/// indicator — everywhere else stays still by design.
class ScanRing extends StatefulWidget {
  final double size;
  final Widget child;
  final Color color;

  const ScanRing({
    super.key,
    required this.child,
    this.size = 96,
    this.color = AppColors.gradientStart,
  });

  @override
  State<ScanRing> createState() => _ScanRingState();
}

class _ScanRingState extends State<ScanRing> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 4))
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _ScanRingPainter(
                  progress: _controller.value,
                  color: widget.color,
                ),
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _ScanRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  _ScanRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;

    // Faint full-circle track
    final track = Paint()
      ..color = AppColors.glassBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius, track);

    // Rotating gradient sweep arc (the "scan")
    const sweepAngle = pi * 0.55;
    final startAngle = progress * 2 * pi;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: sweepAngle,
        colors: [color.withValues(alpha: 0.0), color.withValues(alpha: 0.9)],
        transform: GradientRotation(startAngle),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _ScanRingPainter oldDelegate) => oldDelegate.progress != progress;
}
