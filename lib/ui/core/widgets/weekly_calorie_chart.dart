import 'dart:math' as math;

import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class WeeklyCalorieChart extends StatefulWidget {
  const WeeklyCalorieChart({
    super.key,
    required this.days,
    required this.goalCalories,
  });

  final List<MapEntry<DateTime, int>> days;
  final int goalCalories;

  @override
  State<WeeklyCalorieChart> createState() => _WeeklyCalorieChartState();
}

class _WeeklyCalorieChartState extends State<WeeklyCalorieChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _barController;

  @override
  void initState() {
    super.initState();
    _barController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant WeeklyCalorieChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.days.length != widget.days.length ||
        oldWidget.goalCalories != widget.goalCalories) {
      _barController
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _barController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    final goalCalories = widget.goalCalories;
    final maxLogged = days.fold<int>(
      goalCalories,
      (maxVal, entry) => math.max(maxVal, entry.value),
    );
    final safeMax = math.max(maxLogged, 1);
    final goalRatio = (goalCalories / safeMax).clamp(0.0, 1.0).toDouble();
    final dayLabelFmt = DateFormat('E');
    final now = DateTime.now();

    return SizedBox(
      height: 164,
      child: AnimatedBuilder(
        animation: _barController,
        builder: (context, _) {
          return Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const topLabelSpace = 20.0;
                    final barAreaHeight =
                        math.max(10.0, constraints.maxHeight - topLabelSpace);
                    final goalLineBottom = barAreaHeight * goalRatio;

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Subtle dashed goal line
                        Positioned(
                          left: 2,
                          right: 2,
                          bottom: goalLineBottom,
                          child: CustomPaint(
                            size: const Size(double.infinity, 1),
                            painter: _DashedGoalLinePainter(
                              color: AppColors.emberGold.withAlpha(115),
                            ),
                          ),
                        ),
                        // Bars
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(days.length, (index) {
                            final entry = days[index];
                            final ratio =
                                (entry.value / safeMax).clamp(0.0, 1.0).toDouble();
                            final start =
                                (index * 0.08).clamp(0.0, 0.52).toDouble();
                            final end =
                                (start + 0.48).clamp(0.0, 1.0).toDouble();
                            final t = Curves.easeOutCubic.transform(
                              Interval(start, end)
                                  .transform(_barController.value),
                            );
                            final isUnlogged = entry.value == 0;
                            final isOver = entry.value > goalCalories;
                            final isOnTarget = !isUnlogged && !isOver;
                            final targetHeight = isUnlogged
                                ? 6.0
                                : math.max(8.0, barAreaHeight * ratio);
                            final animatedHeight =
                                isUnlogged ? 6.0 : targetHeight * t;

                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Opacity(
                                      opacity: t.clamp(0.0, 1.0).toDouble(),
                                      child: Text(
                                        isUnlogged ? '-' : '${entry.value}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: isOver
                                              ? AppColors.overLimit
                                              : AppColors.textSecondary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Container(
                                      height: animatedHeight,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        color: isUnlogged
                                            ? AppColors.borderDark
                                            : null,
                                        gradient: isUnlogged
                                            ? null
                                            : LinearGradient(
                                                begin: Alignment.bottomCenter,
                                                end: Alignment.topCenter,
                                                colors: isOver
                                                    ? [
                                                        AppColors.overLimit
                                                            .withAlpha(185),
                                                        AppColors.overLimit,
                                                      ]
                                                    : const [
                                                        AppColors.primaryDark,
                                                        AppColors.primary,
                                                        AppColors.primaryLight,
                                                      ],
                                              ),
                                        border: isOnTarget
                                            ? const Border(
                                                top: BorderSide(
                                                  color: AppColors.emberGold,
                                                  width: 2.2,
                                                ),
                                              )
                                            : null,
                                        boxShadow: isOnTarget
                                            ? [
                                                BoxShadow(
                                                  color: AppColors.primary
                                                      .withAlpha(
                                                    (70 * t).round(),
                                                  ),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, -2),
                                                ),
                                              ]
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: days.map((entry) {
                  final isToday = entry.key.year == now.year &&
                      entry.key.month == now.month &&
                      entry.key.day == now.day;
                  return Expanded(
                    child: Center(
                      child: Text(
                        dayLabelFmt.format(entry.key).substring(0, 1),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isToday ? FontWeight.w800 : FontWeight.w600,
                          color: isToday
                              ? AppColors.primaryLight
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DashedGoalLinePainter extends CustomPainter {
  _DashedGoalLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    const dash = 5.0;
    const gap = 4.0;
    var x = 0.0;
    while (x < size.width) {
      final endX = math.min(x + dash, size.width);
      canvas.drawLine(Offset(x, 0), Offset(endX, 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedGoalLinePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
