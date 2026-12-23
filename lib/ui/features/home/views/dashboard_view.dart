import 'package:calorie_track/domain/models/meal_entry.dart';
import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:calorie_track/ui/core/widgets/calorie_ring.dart';
import 'package:calorie_track/ui/core/widgets/macro_bar.dart';
import 'package:calorie_track/ui/core/widgets/water_tracker_card.dart';
import 'package:calorie_track/ui/features/food_log/views/add_food_sheet.dart';
import 'package:calorie_track/ui/features/food_log/views/food_detail_sheet.dart';
import 'package:calorie_track/ui/features/home/view_models/calorie_view_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({
    super.key,
    required this.viewModel,
    this.streakKey,
    this.heroKey,
    this.waterKey,
    this.quickAddKey,
    this.mealsKey,
    this.onReplayGuide,
  });

  final CalorieViewModel viewModel;
  final GlobalKey? streakKey;
  final GlobalKey? heroKey;
  final GlobalKey? waterKey;
  final GlobalKey? quickAddKey;
  final GlobalKey? mealsKey;
  final VoidCallback? onReplayGuide;

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;

  CalorieViewModel get viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: viewModel.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      viewModel.selectDate(picked);
    }
  }

  Widget _staggered(int index, Widget child) {
    final start = (index * 0.08).clamp(0.0, 0.56).toDouble();
    final end = (start + 0.44).clamp(0.0, 1.0).toDouble();
    final animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, inner) {
          return Transform.translate(
            offset: Offset(0, 18 * (1 - animation.value)),
            child: inner,
          );
        },
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = viewModel.dailySummary;
    final goals = viewModel.goals;
    final favorites = viewModel.favoriteFoods;
    final streakDays = viewModel.currentStreakDays;
    final dateLabel = viewModel.isSelectedDateToday
        ? 'Today'
        : DateFormat('EEE, MMM d').format(viewModel.selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              key: widget.streakKey,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    viewModel.profile == null
                        ? 'CalBurn'
                        : 'Hey, ${viewModel.profile!.name}!',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (streakDays > 0) ...[
                  const SizedBox(width: 8),
                  _StreakBadge(days: streakDays),
                ],
              ],
            ),
            if (viewModel.profile != null)
              const Text(
                'CalBurn',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        actions: [
          if (!viewModel.isSelectedDateToday)
            TextButton(
              onPressed: viewModel.jumpToToday,
              child: const Text('Today'),
            ),
          if (widget.onReplayGuide != null)
            IconButton(
              tooltip: 'Replay Guide',
              onPressed: widget.onReplayGuide,
              icon: const Icon(
                Icons.help_outline_rounded,
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          // Date switcher
          _staggered(
            0,
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => viewModel.shiftDateByDays(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => _pickDate(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: AppColors.primaryLight,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                dateLabel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => viewModel.shiftDateByDays(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Hero calorie & macros summary card
          _staggered(
            1,
            Card(
              key: widget.heroKey,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _SummaryStat(
                          label: 'Goal',
                          value: '${goals.dailyCalories}',
                          unit: 'kcal',
                        ),
                        CalorieRing(
                          consumed: summary.calories,
                          goal: goals.dailyCalories,
                          size: 156,
                        ),
                        _SummaryStat(
                          label: 'Eaten',
                          value: '${summary.calories}',
                          unit: 'kcal',
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: MacroBar(
                            label: 'Protein',
                            grams: summary.proteinGrams,
                            goalGrams: goals.proteinGrams,
                            color: AppColors.protein,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: MacroBar(
                            label: 'Carbs',
                            grams: summary.carbsGrams,
                            goalGrams: goals.carbsGrams,
                            color: AppColors.carbs,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: MacroBar(
                            label: 'Fat',
                            grams: summary.fatGrams,
                            goalGrams: goals.fatGrams,
                            color: AppColors.fat,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Compact water tracker card
          _staggered(
            2,
            WaterTrackerCard(
              key: widget.waterKey,
              currentMl: viewModel.waterMlForSelectedDate,
              goalMl: viewModel.waterGoalMl,
              onAdd: () => viewModel.addWater(),
              onRemove: () => viewModel.removeWater(),
            ),
          ),
          const SizedBox(height: 18),

          // Quick-Add Favorites strip
          if (favorites.isNotEmpty) ...[
            _staggered(
              3,
              Column(
                key: widget.quickAddKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'Quick Add Favorites',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: favorites.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final food = favorites[index];
                        return ActionChip(
                          avatar: const Icon(
                            Icons.bolt_rounded,
                            size: 16,
                            color: AppColors.primaryLight,
                          ),
                          label: Text('${food.name} (${food.calories})'),
                          backgroundColor: AppColors.surfaceDark,
                          side: const BorderSide(color: AppColors.borderDark),
                          onPressed: () async {
                            final mealType = _suggestedMealTypeForNow();
                            await viewModel.logFood(
                              food: food,
                              mealType: mealType,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Quick-added ${food.name} to ${mealType.label}',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // Meal groups
          ...List.generate(MealType.values.length, (idx) {
            final mealType = MealType.values[idx];
            final entries = viewModel.mealsForType(mealType);
            final mealCalories = viewModel.caloriesForMealType(mealType);
            final suggestedBudget = viewModel.suggestedBudgetForMeal(mealType);
            final yesterdayEntries = viewModel.yesterdayMealsForType(mealType);

            return _staggered(
              idx + 4,
              Padding(
                key: idx == 0 ? widget.mealsKey : null,
                padding: const EdgeInsets.only(bottom: 12),
                child: _MealSectionCard(
                  mealType: mealType,
                  totalCalories: mealCalories,
                  entries: entries,
                  suggestedBudget: suggestedBudget,
                  hasYesterdayEntries: yesterdayEntries.isNotEmpty,
                  onCopyFromYesterday: () async {
                    await viewModel.copyMealFromYesterday(mealType);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "Copied yesterday's ${mealType.label.toLowerCase()}",
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  onAddTap: () => showAddFoodSheet(
                    context: context,
                    viewModel: viewModel,
                    initialMealType: mealType,
                  ),
                  onInspectEntry: (entry) => showFoodDetailSheet(
                    context: context,
                    viewModel: viewModel,
                    entry: entry,
                  ),
                  onDeleteEntry: (entry) => viewModel.deleteMealEntry(entry.id),
                  onAdjustServings: (entry, servings) =>
                      viewModel.updateMealServings(entry.id, servings),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  static MealType _suggestedMealTypeForNow() {
    final hour = DateTime.now().hour;
    if (hour < 11) {
      return MealType.breakfast;
    }
    if (hour < 15) {
      return MealType.lunch;
    }
    if (hour < 21) {
      return MealType.dinner;
    }
    return MealType.snacks;
  }
}

class _StreakBadge extends StatefulWidget {
  const _StreakBadge({required this.days});

  final int days;

  @override
  State<_StreakBadge> createState() => _StreakBadgeState();
}

class _StreakBadgeState extends State<_StreakBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        final t = _glowController.value;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              colors: [
                AppColors.primaryDark.withAlpha(190),
                AppColors.primary.withAlpha(220),
              ],
            ),
            border: Border.all(
              color: AppColors.emberGold.withAlpha((120 + (80 * t)).round()),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withAlpha((70 + (75 * t)).round()),
                blurRadius: 8 + (6 * t),
              ),
            ],
          ),
          child: child,
        );
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            size: 13,
            color: AppColors.emberGold,
          ),
          const SizedBox(width: 2),
          Text(
            '${widget.days}d',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          unit,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _MealSectionCard extends StatelessWidget {
  const _MealSectionCard({
    required this.mealType,
    required this.totalCalories,
    required this.entries,
    required this.suggestedBudget,
    required this.hasYesterdayEntries,
    required this.onCopyFromYesterday,
    required this.onAddTap,
    required this.onInspectEntry,
    required this.onDeleteEntry,
    required this.onAdjustServings,
  });

  final MealType mealType;
  final int totalCalories;
  final List<MealEntry> entries;
  final int suggestedBudget;
  final bool hasYesterdayEntries;
  final VoidCallback onCopyFromYesterday;
  final VoidCallback onAddTap;
  final ValueChanged<MealEntry> onInspectEntry;
  final ValueChanged<MealEntry> onDeleteEntry;
  final void Function(MealEntry entry, double servings) onAdjustServings;

  IconData get _icon {
    switch (mealType) {
      case MealType.breakfast:
        return Icons.wb_sunny_outlined;
      case MealType.lunch:
        return Icons.lunch_dining_outlined;
      case MealType.dinner:
        return Icons.dinner_dining_outlined;
      case MealType.snacks:
        return Icons.cookie_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final showBudgetHint = entries.isEmpty && suggestedBudget > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(32),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(_icon, size: 20, color: AppColors.primaryLight),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mealType.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        showBudgetHint
                            ? '~$suggestedBudget kcal left for ${mealType.label}'
                            : '$totalCalories kcal',
                        style: TextStyle(
                          fontSize: 12,
                          color: showBudgetHint
                              ? AppColors.primaryLight
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: onAddTap,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            if (hasYesterdayEntries) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: onCopyFromYesterday,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundMid,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.primary.withAlpha(90),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 14,
                            color: AppColors.primaryLight,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Same as yesterday',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (entries.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Divider(height: 1, color: AppColors.borderDark),
              const SizedBox(height: 6),
              ...entries.map((entry) {
                final servingsText =
                    entry.servings == entry.servings.roundToDouble()
                        ? '${entry.servings.toInt()}x'
                        : '${entry.servings.toStringAsFixed(1)}x';

                return _AnimatedMealEntry(
                  key: ValueKey<String>(entry.id),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onInspectEntry(entry),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Text(
                                      '$servingsText ${entry.servingLabel}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withAlpha(26),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'More ›',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryLight,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${entry.totalCalories}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert, size: 18),
                            onSelected: (value) {
                              if (value == 'inc') {
                                onAdjustServings(entry, entry.servings + 0.5);
                              } else if (value == 'dec') {
                                onAdjustServings(entry, entry.servings - 0.5);
                              } else if (value == 'del') {
                                onDeleteEntry(entry);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'inc',
                                child: Text('+0.5 serving'),
                              ),
                              PopupMenuItem(
                                value: 'dec',
                                child: Text('-0.5 serving'),
                              ),
                              PopupMenuItem(
                                value: 'del',
                                child: Text(
                                  'Delete',
                                  style: TextStyle(color: AppColors.overLimit),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnimatedMealEntry extends StatelessWidget {
  const _AnimatedMealEntry({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (context, value, inner) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - value)),
            child: Transform.scale(
              scale: 0.97 + (0.03 * value),
              alignment: Alignment.centerLeft,
              child: inner,
            ),
          ),
        );
      },
      child: child,
    );
  }
}
