import 'dart:math' as math;

import 'package:calorie_track/domain/models/meal_entry.dart';
import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:calorie_track/ui/features/home/view_models/calorie_view_model.dart';
import 'package:flutter/material.dart';

Future<void> showFoodDetailSheet({
  required BuildContext context,
  required CalorieViewModel viewModel,
  required MealEntry entry,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _FoodDetailSheet(
      viewModel: viewModel,
      entry: entry,
    ),
  );
}

class _FoodDetailSheet extends StatefulWidget {
  const _FoodDetailSheet({
    required this.viewModel,
    required this.entry,
  });

  final CalorieViewModel viewModel;
  final MealEntry entry;

  @override
  State<_FoodDetailSheet> createState() => _FoodDetailSheetState();
}

class _FoodDetailSheetState extends State<_FoodDetailSheet> {
  late double _servings;

  static const List<double> _presets = [0.5, 1.0, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    _servings = widget.entry.servings;
  }

  String _formatServings(double value) {
    return value == value.roundToDouble()
        ? '${value.toInt()}x'
        : '${value.toStringAsFixed(1)}x';
  }

  Future<void> _setServings(double value) async {
    final clamped = value.clamp(0.5, 20.0).toDouble();
    final rounded = (clamped * 2).round() / 2.0;
    if (rounded == _servings) {
      return;
    }
    setState(() => _servings = rounded);
    await widget.viewModel.updateMealServings(widget.entry.id, rounded);
  }

  Future<void> _deleteEntry() async {
    await widget.viewModel.deleteMealEntry(widget.entry.id);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final goals = widget.viewModel.goals;

    final totalCalories = entry.caloriesPerServing * _servings;
    final proteinGrams = entry.proteinPerServing * _servings;
    final carbsGrams = entry.carbsPerServing * _servings;
    final fatGrams = entry.fatPerServing * _servings;

    final proteinKcal = proteinGrams * 4.0;
    final carbsKcal = carbsGrams * 4.0;
    final fatKcal = fatGrams * 9.0;
    final macroKcalSum = math.max(proteinKcal + carbsKcal + fatKcal, 0.001);
    final mealKcalDenom = totalCalories > 0 ? totalCalories : macroKcalSum;

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(
          top: BorderSide(color: AppColors.borderDark),
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderDark,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header: Name + Meal type badge + Close
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withAlpha(32),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.primary.withAlpha(110),
                          ),
                        ),
                        child: Text(
                          entry.mealType.label,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryLight,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        entry.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_formatServings(_servings)} ${entry.servingLabel}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Total calories headline + macro split bar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.backgroundMid,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: totalCalories),
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        builder: (context, animated, _) {
                          return Text(
                            '${animated.round()}',
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.8,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'kcal',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryLight,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _MacroSplitBar(
                    proteinKcal: proteinKcal,
                    carbsKcal: carbsKcal,
                    fatKcal: fatKcal,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Detailed macro cards (spelled out)
            _MacroDetailCard(
              label: 'Protein',
              grams: proteinGrams,
              macroKcal: proteinKcal,
              mealCalories: mealKcalDenom,
              dailyGoalGrams: goals.proteinGrams,
              color: AppColors.protein,
            ),
            const SizedBox(height: 10),
            _MacroDetailCard(
              label: 'Carbs',
              grams: carbsGrams,
              macroKcal: carbsKcal,
              mealCalories: mealKcalDenom,
              dailyGoalGrams: goals.carbsGrams,
              color: AppColors.carbs,
            ),
            const SizedBox(height: 10),
            _MacroDetailCard(
              label: 'Fat',
              grams: fatGrams,
              macroKcal: fatKcal,
              mealCalories: mealKcalDenom,
              dailyGoalGrams: goals.fatGrams,
              color: AppColors.fat,
            ),
            const SizedBox(height: 16),

            // Serving stepper + presets
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.backgroundMid,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Servings',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      _StepperButton(
                        icon: Icons.remove_rounded,
                        onPressed: _servings > 0.5
                            ? () => _setServings(_servings - 0.5)
                            : null,
                      ),
                      SizedBox(
                        width: 56,
                        child: Text(
                          _formatServings(_servings),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      _StepperButton(
                        icon: Icons.add_rounded,
                        onPressed: _servings < 20.0
                            ? () => _setServings(_servings + 0.5)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: List.generate(_presets.length, (index) {
                      final preset = _presets[index];
                      final selected = (_servings - preset).abs() < 0.01;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: index == _presets.length - 1 ? 0 : 8,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => _setServings(preset),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary.withAlpha(42)
                                    : AppColors.surfaceDark,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primaryLight
                                      : AppColors.borderDark,
                                ),
                              ),
                              child: Text(
                                _formatServings(preset),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? AppColors.primaryLight
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Delete button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _deleteEntry,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.overLimit,
                  side: BorderSide(color: AppColors.overLimit.withAlpha(140)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text(
                  'Delete entry',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroSplitBar extends StatelessWidget {
  const _MacroSplitBar({
    required this.proteinKcal,
    required this.carbsKcal,
    required this.fatKcal,
  });

  final double proteinKcal;
  final double carbsKcal;
  final double fatKcal;

  @override
  Widget build(BuildContext context) {
    final total = proteinKcal + carbsKcal + fatKcal;
    if (total <= 0) {
      return Container(
        height: 10,
        decoration: BoxDecoration(
          color: AppColors.borderDark,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }

    final pFlex = math.max(1, (proteinKcal / total * 1000).round());
    final cFlex = math.max(1, (carbsKcal / total * 1000).round());
    final fFlex = math.max(1, (fatKcal / total * 1000).round());

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 10,
        child: Row(
          children: [
            if (proteinKcal > 0)
              Expanded(
                flex: pFlex,
                child: Container(color: AppColors.protein),
              ),
            if (carbsKcal > 0)
              Expanded(
                flex: cFlex,
                child: Container(color: AppColors.carbs),
              ),
            if (fatKcal > 0)
              Expanded(
                flex: fFlex,
                child: Container(color: AppColors.fat),
              ),
          ],
        ),
      ),
    );
  }
}

class _MacroDetailCard extends StatelessWidget {
  const _MacroDetailCard({
    required this.label,
    required this.grams,
    required this.macroKcal,
    required this.mealCalories,
    required this.dailyGoalGrams,
    required this.color,
  });

  final String label;
  final double grams;
  final double macroKcal;
  final double mealCalories;
  final int dailyGoalGrams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final safeGoal = dailyGoalGrams <= 0 ? 1 : dailyGoalGrams;
    final pctOfGoal = ((grams / safeGoal) * 100).clamp(0.0, 999.0).toDouble();
    final progress = (grams / safeGoal).clamp(0.0, 1.0).toDouble();
    final pctOfMeal = mealCalories > 0
        ? ((macroKcal / mealCalories) * 100).clamp(0.0, 100.0).toDouble()
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.backgroundMid,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withAlpha(85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: grams),
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                builder: (context, animated, _) {
                  return Text(
                    '${animated.toStringAsFixed(1)} g',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 7,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: color.withAlpha(38)),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: value,
                        child: Container(
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Text(
                '${macroKcal.round()} kcal  •  ${pctOfMeal.round()}% of meal',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '${pctOfGoal.round()}% of daily goal',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Material(
      color: AppColors.surfaceDark,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: enabled
                  ? AppColors.primary.withAlpha(110)
                  : AppColors.borderDark,
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color: enabled
                ? AppColors.primaryLight
                : AppColors.textSecondary.withAlpha(110),
          ),
        ),
      ),
    );
  }
}
