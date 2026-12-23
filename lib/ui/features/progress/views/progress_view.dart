import 'package:calorie_track/domain/models/weight_entry.dart';
import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:calorie_track/ui/core/widgets/weekly_calorie_chart.dart';
import 'package:calorie_track/ui/core/widgets/weight_trend_chart.dart';
import 'package:calorie_track/ui/features/home/view_models/calorie_view_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum _RangeFilter {
  week('7D', 7),
  month('30D', 30),
  all('All', null);

  const _RangeFilter(this.label, this.days);
  final String label;
  final int? days;
}

class ProgressView extends StatefulWidget {
  const ProgressView({super.key, required this.viewModel});

  final CalorieViewModel viewModel;

  @override
  State<ProgressView> createState() => _ProgressViewState();
}

class _ProgressViewState extends State<ProgressView>
    with SingleTickerProviderStateMixin {
  _RangeFilter _range = _RangeFilter.month;
  late final AnimationController _entranceController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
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

  List<WeightEntry> _filteredWeights() {
    final all = widget.viewModel.weightEntries;
    final days = _range.days;
    if (days == null) {
      return all.toList();
    }
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return all.where((entry) => !entry.recordedAt.isBefore(cutoff)).toList();
  }

  Future<void> _showLogWeightDialog() async {
    final formKey = GlobalKey<FormState>();
    final latest = widget.viewModel.latestWeight;
    final weightController = TextEditingController(
      text: latest != null ? latest.weightKg.toStringAsFixed(1) : '',
    );
    final noteController = TextEditingController();
    var selectedDate = DateTime.now();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Log Weight'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: weightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Weight (kg)',
                        hintText: 'e.g. 72.4',
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(value ?? '');
                        if (parsed == null || parsed <= 10 || parsed > 400) {
                          return 'Enter a valid weight in kg';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        hintText: 'Morning weigh-in',
                      ),
                    ),
                    const SizedBox(height: 10),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today_outlined),
                      title: Text(
                        DateFormat('EEE, MMM d, yyyy').format(selectedDate),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.of(context).pop(true);
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true) {
      final weight = double.parse(weightController.text.trim());
      await widget.viewModel.logWeight(
        weightKg: weight,
        recordedAt: selectedDate,
        note: noteController.text,
      );
    }

    weightController.dispose();
    noteController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final filteredWeights = _filteredWeights();
    final latest = vm.latestWeight;
    final delta = vm.weightDeltaKg;
    final projectedDate = vm.projectedGoalDate;
    final weeklySlope = vm.weeklyWeightChangeKg;
    final consistency = vm.last28DaysConsistency;
    final milestones = vm.milestones;
    final dateFmt = DateFormat('MMM d, yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _showLogWeightDialog,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Weight'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        children: [
          // Stats row with animated count-up
          _staggered(
            0,
            Row(
              children: [
                Expanded(
                  child: _AnimatedStatCard(
                    label: 'Current',
                    numericValue: latest?.weightKg,
                    suffix: ' kg',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AnimatedStatCard(
                    label: 'Target',
                    numericValue: vm.goals.targetWeightKg,
                    suffix: ' kg',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AnimatedStatCard(
                    label: 'Change',
                    numericValue: delta,
                    suffix: ' kg',
                    showSign: true,
                    valueColor: delta == null
                        ? AppColors.textPrimary
                        : (delta <= 0
                            ? AppColors.primaryLight
                            : AppColors.carbs),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Projected goal date pill
          _staggered(
            1,
            _ProjectedGoalPill(
              projectedDate: projectedDate,
              weeklyChangeKg: weeklySlope,
            ),
          ),
          const SizedBox(height: 14),

          // Weight trend chart card
          _staggered(
            2,
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Weight Trend',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        ..._RangeFilter.values.map((filter) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChoiceChip(
                              label: Text(filter.label),
                              selected: _range == filter,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) =>
                                  setState(() => _range = filter),
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        _LegendDot(color: AppColors.primary, label: 'Weight'),
                        SizedBox(width: 14),
                        _LegendDot(
                          color: AppColors.carbs,
                          label: 'Target line',
                        ),
                        Spacer(),
                        Text(
                          'Tap or drag to inspect',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    WeightTrendChart(
                      entries: filteredWeights,
                      targetWeightKg: vm.goals.targetWeightKg,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Last 7 days calorie intake
          _staggered(
            3,
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '7-Day Calorie Intake',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Text(
                          'Goal ${vm.goals.dailyCalories}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    WeeklyCalorieChart(
                      days: vm.lastSevenDaysCalories,
                      goalCalories: vm.goals.dailyCalories,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 28-Day Consistency Heatmap
          _staggered(
            4,
            _ConsistencyHeatmapCard(
              values: consistency,
              controller: _entranceController,
            ),
          ),
          const SizedBox(height: 14),

          // 7-Day Averages card
          _staggered(
            5,
            _WeeklyAveragesCard(
              avgProtein: vm.avg7DayProtein,
              avgCarbs: vm.avg7DayCarbs,
              avgFat: vm.avg7DayFat,
              avgWaterMl: vm.avg7DayWaterMl,
            ),
          ),
          const SizedBox(height: 14),

          // Milestone Badges
          _staggered(
            6,
            _MilestonesSection(milestones: milestones),
          ),
          const SizedBox(height: 18),

          // History list
          _staggered(
            7,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'Weight History',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
                if (vm.weightEntries.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Tap "+ Weight" above to record your first weigh-in.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                else
                  Card(
                    child: Column(
                      children: vm.weightEntries.reversed.map((entry) {
                        return ListTile(
                          leading: const Icon(
                            Icons.monitor_weight_outlined,
                            color: AppColors.primaryLight,
                          ),
                          title: Text(
                            '${entry.weightKg.toStringAsFixed(1)} kg',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            entry.note == null
                                ? dateFmt.format(entry.recordedAt)
                                : '${dateFmt.format(entry.recordedAt)}  •  ${entry.note}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.textSecondary,
                            ),
                            onPressed: () => vm.deleteWeightEntry(entry.id),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedStatCard extends StatelessWidget {
  const _AnimatedStatCard({
    required this.label,
    required this.numericValue,
    required this.suffix,
    this.showSign = false,
    this.valueColor = AppColors.textPrimary,
  });

  final String label;
  final double? numericValue;
  final String suffix;
  final bool showSign;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            if (numericValue == null)
              Text(
                '--',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: valueColor,
                ),
              )
            else
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: numericValue!),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                builder: (context, animated, _) {
                  final prefix =
                      showSign && animated >= 0 ? '+' : '';
                  return Text(
                    '$prefix${animated.toStringAsFixed(1)}$suffix',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: valueColor,
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _ProjectedGoalPill extends StatelessWidget {
  const _ProjectedGoalPill({
    required this.projectedDate,
    required this.weeklyChangeKg,
  });

  final DateTime? projectedDate;
  final double? weeklyChangeKg;

  @override
  Widget build(BuildContext context) {
    final hasProjection = projectedDate != null;
    final dateText = hasProjection
        ? DateFormat('MMM d').format(projectedDate!)
        : null;
    final rateText = weeklyChangeKg != null
        ? '~${weeklyChangeKg!.abs().toStringAsFixed(1)} kg/wk'
        : null;

    final label = hasProjection
        ? (rateText != null
            ? 'Est. goal hit: $dateText ($rateText)'
            : 'Est. goal hit: $dateText')
        : 'Keep logging weigh-ins to unlock your goal projection';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: hasProjection
            ? AppColors.primary.withAlpha(28)
            : AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasProjection
              ? AppColors.primary.withAlpha(115)
              : AppColors.borderDark,
        ),
        boxShadow: hasProjection
            ? [
                BoxShadow(
                  color: AppColors.primary.withAlpha(32),
                  blurRadius: 12,
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasProjection
                ? Icons.auto_awesome_rounded
                : Icons.timeline_rounded,
            size: 16,
            color: hasProjection
                ? AppColors.emberGold
                : AppColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: hasProjection
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsistencyHeatmapCard extends StatelessWidget {
  const _ConsistencyHeatmapCard({
    required this.values,
    required this.controller,
  });

  final List<int> values;
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final loggedDays = values.where((v) => v > 0).length;
    final goalHitDays = values.where((v) => v >= 2).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '28-Day Consistency',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  '$loggedDays/28 logged • $goalHitDays on goal',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: values.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.5,
              ),
              itemBuilder: (context, index) {
                final status = values[index];
                final start = (index * 0.025).clamp(0.0, 0.7).toDouble();
                final end = (start + 0.3).clamp(0.0, 1.0).toDouble();
                final anim = CurvedAnimation(
                  parent: controller,
                  curve: Interval(start, end, curve: Curves.easeOutBack),
                );
                final Color fillColor;
                final Color borderColor;
                if (status >= 2) {
                  fillColor = AppColors.primary;
                  borderColor = AppColors.emberGold.withAlpha(155);
                } else if (status == 1) {
                  fillColor = AppColors.carbs.withAlpha(140);
                  borderColor = AppColors.carbs.withAlpha(200);
                } else {
                  fillColor = AppColors.backgroundMid;
                  borderColor = AppColors.borderDark;
                }

                return AnimatedBuilder(
                  animation: anim,
                  builder: (context, child) {
                    final scale = 0.6 + (0.4 * anim.value);
                    return Opacity(
                      opacity: anim.value.clamp(0.0, 1.0).toDouble(),
                      child: Transform.scale(scale: scale, child: child),
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: fillColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: borderColor),
                      boxShadow: status >= 2
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withAlpha(75),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const _LegendDot(
                  color: AppColors.borderDark,
                  label: 'Missed',
                ),
                const SizedBox(width: 12),
                _LegendDot(
                  color: AppColors.carbs.withAlpha(180),
                  label: 'Logged',
                ),
                const SizedBox(width: 12),
                const _LegendDot(
                  color: AppColors.primary,
                  label: 'On goal',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyAveragesCard extends StatelessWidget {
  const _WeeklyAveragesCard({
    required this.avgProtein,
    required this.avgCarbs,
    required this.avgFat,
    required this.avgWaterMl,
  });

  final double avgProtein;
  final double avgCarbs;
  final double avgFat;
  final double avgWaterMl;

  @override
  Widget build(BuildContext context) {
    final avgWaterL = avgWaterMl / 1000.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '7-Day Averages',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _AveragePill(
                    label: 'Protein',
                    value: '${avgProtein.round()}g',
                    color: AppColors.protein,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AveragePill(
                    label: 'Carbs',
                    value: '${avgCarbs.round()}g',
                    color: AppColors.carbs,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AveragePill(
                    label: 'Fat',
                    value: '${avgFat.round()}g',
                    color: AppColors.fat,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AveragePill(
                    label: 'Water',
                    value: '${avgWaterL.toStringAsFixed(1)}L',
                    color: const Color(0xFF38BDF8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AveragePill extends StatelessWidget {
  const _AveragePill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.backgroundMid,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(85)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestonesSection extends StatelessWidget {
  const _MilestonesSection({required this.milestones});

  final List<({String id, String label, bool unlocked})> milestones;

  IconData _iconForId(String id) {
    switch (id) {
      case 'first_log':
        return Icons.rocket_launch_rounded;
      case 'streak_3':
        return Icons.local_fire_department_rounded;
      case 'streak_7':
        return Icons.whatshot_rounded;
      case 'kg_down_1':
        return Icons.trending_down_rounded;
      case 'hydration_hero':
        return Icons.water_drop_rounded;
      default:
        return Icons.emoji_events_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unlockedCount = milestones.where((m) => m.unlocked).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Milestones',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  '$unlockedCount / ${milestones.length} unlocked',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 82,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: milestones.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final badge = milestones[index];
                  final unlocked = badge.unlocked;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 104,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: unlocked
                          ? AppColors.primary.withAlpha(34)
                          : AppColors.backgroundMid,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: unlocked
                            ? AppColors.emberGold.withAlpha(155)
                            : AppColors.borderDark,
                      ),
                      boxShadow: unlocked
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withAlpha(55),
                                blurRadius: 10,
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _iconForId(badge.id),
                          size: 22,
                          color: unlocked
                              ? AppColors.emberGold
                              : AppColors.textSecondary.withAlpha(110),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          badge.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: unlocked
                                ? AppColors.textPrimary
                                : AppColors.textSecondary.withAlpha(130),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
