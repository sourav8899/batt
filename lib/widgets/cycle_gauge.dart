import 'dart:math';
import 'package:flutter/material.dart';

class CycleGauge extends StatefulWidget {
  final int cycleCount;
  final int maxCycles;
  final Color? primaryColor;
  final Color? secondaryColor;

  const CycleGauge({
    super.key,
    required this.cycleCount,
    this.maxCycles = 1000,
    this.primaryColor,
    this.secondaryColor,
  });

  @override
  State<CycleGauge> createState() => _CycleGaugeState();
}

class _CycleGaugeState extends State<CycleGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(CycleGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cycleCount != widget.cycleCount) {
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = widget.primaryColor ?? theme.colorScheme.primary;
    final secondary = widget.secondaryColor ?? theme.colorScheme.tertiary;
    final isUnknown = widget.cycleCount < 0;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          painter: _GaugePainter(
            progress: isUnknown ? 0 : (_animation.value * widget.cycleCount / widget.maxCycles).clamp(0.0, 1.0),
            primaryColor: primary,
            secondaryColor: secondary,
            trackColor: theme.colorScheme.surfaceContainerHighest,
            animationValue: _animation.value,
          ),
          child: SizedBox(
            width: 220,
            height: 220,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isUnknown
                        ? '—'
                        : '${(_animation.value * widget.cycleCount).round()}',
                    style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isUnknown ? 'unavailable' : 'cycles',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurfaceVariant,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double progress;
  final Color primaryColor;
  final Color secondaryColor;
  final Color trackColor;
  final double animationValue;

  _GaugePainter({
    required this.progress,
    required this.primaryColor,
    required this.secondaryColor,
    required this.trackColor,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 16;
    const startAngle = 135 * pi / 180;
    const sweepTotal = 270 * pi / 180;
    const strokeWidth = 14.0;

    // Track (background arc)
    final trackPaint = Paint()
      ..color = trackColor.withAlpha(100)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepTotal,
      false,
      trackPaint,
    );

    if (progress <= 0) return;

    // Gradient arc
    final sweepAngle = sweepTotal * progress;
    final gradient = SweepGradient(
      startAngle: startAngle,
      endAngle: startAngle + sweepAngle,
      colors: [primaryColor, secondaryColor, primaryColor],
      stops: const [0.0, 0.5, 1.0],
    );

    final progressPaint = Paint()
      ..shader = gradient.createShader(
        Rect.fromCircle(center: center, radius: radius),
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );

    // Glow dot at the end of the arc
    if (animationValue > 0.1) {
      final dotAngle = startAngle + sweepAngle;
      final dotCenter = Offset(
        center.dx + radius * cos(dotAngle),
        center.dy + radius * sin(dotAngle),
      );

      // Outer glow
      final glowPaint = Paint()
        ..color = secondaryColor.withAlpha((60 * animationValue).round())
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(dotCenter, 10, glowPaint);

      // Inner dot
      final dotPaint = Paint()..color = Colors.white;
      canvas.drawCircle(dotCenter, 5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.animationValue != animationValue;
  }
}
