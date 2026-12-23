import 'dart:math' as math;

import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:flutter/material.dart';

class MacroDonutChart extends StatefulWidget {
  const MacroDonutChart({
    super.key,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.dailyCalorieGoal,
    this.size = 148,
  });

  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final int dailyCalorieGoal;
  final double size;

  @override
  State<MacroDonutChart> createState() => _MacroDonutChartState();
}

class _MacroDonutChartState extends State<MacroDonutChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;

  double _fromProtein = 0;
  double _fromCarbs = 0;
  double _fromFat = 0;
  double _fromTotalKcal = 0;

  double _toProtein = 0;
  double _toCarbs = 0;
  double _toFat = 0;
  double _toTotalKcal = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _computeTargets(
      proteinGrams: widget.proteinGrams,
      carbsGrams: widget.carbsGrams,
      fatGrams: widget.fatGrams,
    );
    _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant MacroDonutChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.proteinGrams != widget.proteinGrams ||
        oldWidget.carbsGrams != widget.carbsGrams ||
        oldWidget.fatGrams != widget.fatGrams) {
      final t = _curve.value;
      _fromProtein = _lerp(_fromProtein, _toProtein, t);
      _fromCarbs = _lerp(_fromCarbs, _toCarbs, t);
      _fromFat = _lerp(_fromFat, _toFat, t);
      _fromTotalKcal = _lerp(_fromTotalKcal, _toTotalKcal, t);
      _computeTargets(
        proteinGrams: widget.proteinGrams,
        carbsGrams: widget.carbsGrams,
        fatGrams: widget.fatGrams,
      );
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _computeTargets({
    required int proteinGrams,
    required int carbsGrams,
    required int fatGrams,
  }) {
    final pKcal = math.max(0, proteinGrams) * 4;
    final cKcal = math.max(0, carbsGrams) * 4;
    final fKcal = math.max(0, fatGrams) * 9;
    final total = pKcal + cKcal + fKcal;
    _toTotalKcal = total.toDouble();
    if (total <= 0) {
      _toProtein = 0;
      _toCarbs = 0;
      _toFat = 0;
    } else {
      _toProtein = pKcal / total;
      _toCarbs = cKcal / total;
      _toFat = fKcal / total;
    }
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  Widget build(BuildContext context) {
    final proteinKcal = math.max(0, widget.proteinGrams) * 4;
    final carbsKcal = math.max(0, widget.carbsGrams) * 4;
    final fatKcal = math.max(0, widget.fatGrams) * 9;
    final totalKcal = proteinKcal + carbsKcal + fatKcal;
    final diff = totalKcal - widget.dailyCalorieGoal;
    final hasMismatch = totalKcal > 0 && diff.abs() > 120;

    final pPct = totalKcal > 0 ? ((proteinKcal / totalKcal) * 100).round() : 0;
    final cPct = totalKcal > 0 ? ((carbsKcal / totalKcal) * 100).round() : 0;
    final fPct = totalKcal > 0 ? ((fatKcal / totalKcal) * 100).round() : 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            SizedBox(
              width: widget.size,
              height: widget.size,
              child: AnimatedBuilder(
                animation: _curve,
                builder: (context, _) {
                  final t = _curve.value;
                  final p = _lerp(_fromProtein, _toProtein, t);
                  final c = _lerp(_fromCarbs, _toCarbs, t);
                  final f = _lerp(_fromFat, _toFat, t);
                  final kcal = _lerp(_fromTotalKcal, _toTotalKcal, t).round();

                  return CustomPaint(
                    painter: _MacroDonutPainter(
                      proteinRatio: p,
                      carbsRatio: c,
                      fatRatio: f,
                      trackColor: AppColors.borderDark,
                      strokeWidth: 14,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$kcal',
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Text(
                            'macro kcal',
                            style: TextStyle(
                              fontSize: 11,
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
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendRow(
                    label: 'Protein',
                    color: AppColors.protein,
                    grams: math.max(0, widget.proteinGrams),
                    percent: pPct,
                  ),
                  const SizedBox(height: 10),
                  _LegendRow(
                    label: 'Carbs',
                    color: AppColors.carbs,
                    grams: math.max(0, widget.carbsGrams),
                    percent: cPct,
                  ),
                  const SizedBox(height: 10),
                  _LegendRow(
                    label: 'Fat',
                    color: AppColors.fat,
                    grams: math.max(0, widget.fatGrams),
                    percent: fPct,
                  ),
                ],
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: hasMismatch
              ? Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emberGold.withAlpha(22),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.emberGold.withAlpha(90),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: AppColors.emberGold,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Macro total is ${diff > 0 ? '+$diff' : '$diff'} kcal vs your ${widget.dailyCalorieGoal} kcal goal',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.emberGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : totalKcal > 0
                  ? Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withAlpha(18),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.primary.withAlpha(64),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 15,
                              color: AppColors.primaryLight,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Macros balanced with daily calorie goal',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.label,
    required this.color,
    required this.grams,
    required this.percent,
  });

  final String label;
  final Color color;
  final int grams;
  final int percent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withAlpha(110),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Text(
          '${grams}g',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 42,
          alignment: Alignment.centerRight,
          child: Text(
            '$percent%',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _MacroDonutPainter extends CustomPainter {
  _MacroDonutPainter({
    required this.proteinRatio,
    required this.carbsRatio,
    required this.fatRatio,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double proteinRatio;
  final double carbsRatio;
  final double fatRatio;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    final segments = <({double ratio, Color color})>[
      (ratio: proteinRatio, color: AppColors.protein),
      (ratio: carbsRatio, color: AppColors.carbs),
      (ratio: fatRatio, color: AppColors.fat),
    ].where((segment) => segment.ratio > 0.002).toList();

    if (segments.isEmpty) {
      return;
    }

    final gap = segments.length > 1 ? 0.045 : 0.0;
    var startAngle = -math.pi / 2;

    for (final segment in segments) {
      final rawSweep = 2 * math.pi * segment.ratio;
      final drawSweep = math.max(0.01, rawSweep - gap);

      final glowPaint = Paint()
        ..color = segment.color.withAlpha(64)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 3
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

      canvas.drawArc(rect, startAngle + gap / 2, drawSweep, false, glowPaint);

      final arcPaint = Paint()
        ..color = segment.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle + gap / 2, drawSweep, false, arcPaint);
      startAngle += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _MacroDonutPainter oldDelegate) {
    return oldDelegate.proteinRatio != proteinRatio ||
        oldDelegate.carbsRatio != carbsRatio ||
        oldDelegate.fatRatio != fatRatio ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
