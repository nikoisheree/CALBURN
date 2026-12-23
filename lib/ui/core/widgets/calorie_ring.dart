import 'dart:math' as math;

import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:flutter/material.dart';

class CalorieRing extends StatefulWidget {
  const CalorieRing({
    super.key,
    required this.consumed,
    required this.goal,
    this.size = 168,
  });

  final int consumed;
  final int goal;
  final double size;

  @override
  State<CalorieRing> createState() => _CalorieRingState();
}

class _CalorieRingState extends State<CalorieRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  bool get _isOver => widget.consumed > widget.goal;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _isOver ? 1200 : 2200),
    )..repeat(reverse: true);
    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void didUpdateWidget(covariant CalorieRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasOver = oldWidget.consumed > oldWidget.goal;
    if (wasOver != _isOver) {
      _pulseController.duration = Duration(milliseconds: _isOver ? 1200 : 2200);
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeGoal = widget.goal <= 0 ? 1 : widget.goal;
    final rawProgress = widget.consumed / safeGoal;
    final isOver = _isOver;
    final remaining = widget.goal - widget.consumed;
    final displayTarget = isOver ? remaining.abs() : remaining;
    final accentColor = isOver ? AppColors.overLimit : AppColors.primary;

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        final pulse = _pulseAnimation.value;
        final glowAlpha = isOver
            ? (42 + (58 * pulse)).round()
            : (24 + (38 * pulse)).round();
        final glowBlur = isOver ? 22.0 + (14.0 * pulse) : 18.0 + (12.0 * pulse);

        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: accentColor.withAlpha(glowAlpha),
                blurRadius: glowBlur,
                spreadRadius: isOver ? 2.0 * pulse : 1.0 * pulse,
              ),
            ],
          ),
          child: child,
        );
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(
          begin: 0,
          end: rawProgress.clamp(0.0, 1.0).toDouble(),
        ),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (context, animatedProgress, _) {
          return CustomPaint(
            painter: _CalorieRingPainter(
              progress: animatedProgress,
              trackColor: AppColors.borderDark,
              progressColor: accentColor,
              isOver: isOver,
              strokeWidth: 14,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0,
                      end: displayTarget.toDouble(),
                    ),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeOutCubic,
                    builder: (context, animatedValue, _) {
                      return Text(
                        '${animatedValue.round()}',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                          color: isOver
                              ? AppColors.overLimit
                              : AppColors.textPrimary,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isOver ? 'kcal over' : 'kcal left',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  _CalorieRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.isOver,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final bool isOver;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final sweepAngle = 2 * math.pi * progress;

      final glowPaint = Paint()
        ..color = progressColor.withAlpha(isOver ? 110 : 75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

      canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, glowPaint);

      final progressPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      if (isOver) {
        progressPaint.color = progressColor;
      } else {
        progressPaint.shader = const SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
            AppColors.emberGold,
          ],
          stops: [0.0, 0.55, 1.0],
          transform: GradientRotation(-math.pi / 2),
        ).createShader(rect);
      }

      canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, progressPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.isOver != isOver;
  }
}
