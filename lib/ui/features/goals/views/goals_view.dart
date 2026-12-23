import 'package:calorie_track/domain/models/user_goals.dart';
import 'package:calorie_track/domain/models/user_profile.dart';
import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:calorie_track/ui/core/widgets/macro_donut_chart.dart';
import 'package:calorie_track/ui/features/home/view_models/calorie_view_model.dart';
import 'package:flutter/material.dart';

enum _GoalPreset { fatLoss, maintain, leanGain }

enum _WeeklyPace {
  gentle('Gentle', -0.25, 275),
  steady('Steady', -0.5, 550),
  aggressive('Aggressive', -0.75, 825);

  const _WeeklyPace(this.label, this.kgPerWeek, this.kcalDelta);

  final String label;
  final double kgPerWeek;
  final int kcalDelta;
}

class _ActivityOption {
  const _ActivityOption(this.label, this.shortLabel, this.multiplier);

  final String label;
  final String shortLabel;
  final double multiplier;
}

const List<_ActivityOption> _activityOptions = <_ActivityOption>[
  _ActivityOption('Sedentary (desk job)', 'Sedentary', 1.2),
  _ActivityOption('Light (1–3 days/wk)', 'Light', 1.375),
  _ActivityOption('Moderate (3–5 days/wk)', 'Moderate', 1.55),
  _ActivityOption('Active (6–7 days/wk)', 'Active', 1.725),
  _ActivityOption('Athlete (2x/day)', 'Athlete', 1.9),
];

class GoalsView extends StatefulWidget {
  const GoalsView({super.key, required this.viewModel});

  final CalorieViewModel viewModel;

  @override
  State<GoalsView> createState() => _GoalsViewState();
}

class _GoalsViewState extends State<GoalsView>
    with TickerProviderStateMixin {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _profileFormKey = GlobalKey<FormState>();

  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;
  late final TextEditingController _targetWeightController;
  late final TextEditingController _waterGoalController;

  late final TextEditingController _ageController;
  late final TextEditingController _heightController;
  late final TextEditingController _weightController;

  late final TextEditingController _nameController;
  late final TextEditingController _dobController;

  late final AnimationController _entranceController;
  late final AnimationController _savePulseController;

  _GoalPreset _selectedPreset = _GoalPreset.maintain;
  _WeeklyPace _selectedPace = _WeeklyPace.steady;
  bool _calculatorExpanded = false;
  bool _isMale = true;
  int _activityIndex = 2;
  bool _goalsSavedPulse = false;
  bool _profileSaved = false;

  int _previewCalories = 2000;
  int _previewProtein = 140;
  int _previewCarbs = 220;
  int _previewFat = 62;

  @override
  void initState() {
    super.initState();
    final goals = widget.viewModel.goals;
    final profile = widget.viewModel.profile;
    final latestWeight = widget.viewModel.latestWeight?.weightKg;

    _caloriesController = TextEditingController(text: '${goals.dailyCalories}');
    _proteinController = TextEditingController(text: '${goals.proteinGrams}');
    _carbsController = TextEditingController(text: '${goals.carbsGrams}');
    _fatController = TextEditingController(text: '${goals.fatGrams}');
    _targetWeightController = TextEditingController(
      text: goals.targetWeightKg.toStringAsFixed(1),
    );
    _waterGoalController = TextEditingController(text: '${goals.waterGoalMl}');

    _previewCalories = goals.dailyCalories;
    _previewProtein = goals.proteinGrams;
    _previewCarbs = goals.carbsGrams;
    _previewFat = goals.fatGrams;

    _ageController = TextEditingController(
      text: '${profile?.age ?? 28}',
    );
    _heightController = TextEditingController(text: '175');
    _weightController = TextEditingController(
      text: (latestWeight ?? goals.targetWeightKg).toStringAsFixed(1),
    );

    _nameController = TextEditingController(text: profile?.name ?? '');
    _dobController = TextEditingController(text: profile?.formattedDob ?? '');

    _caloriesController.addListener(_syncPreviewFromControllers);
    _proteinController.addListener(_syncPreviewFromControllers);
    _carbsController.addListener(_syncPreviewFromControllers);
    _fatController.addListener(_syncPreviewFromControllers);

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..forward();

    _savePulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _caloriesController.removeListener(_syncPreviewFromControllers);
    _proteinController.removeListener(_syncPreviewFromControllers);
    _carbsController.removeListener(_syncPreviewFromControllers);
    _fatController.removeListener(_syncPreviewFromControllers);

    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _targetWeightController.dispose();
    _waterGoalController.dispose();

    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();

    _nameController.dispose();
    _dobController.dispose();

    _entranceController.dispose();
    _savePulseController.dispose();
    super.dispose();
  }

  void _syncPreviewFromControllers() {
    final c = int.tryParse(_caloriesController.text.trim()) ?? _previewCalories;
    final p = int.tryParse(_proteinController.text.trim()) ?? 0;
    final cb = int.tryParse(_carbsController.text.trim()) ?? 0;
    final f = int.tryParse(_fatController.text.trim()) ?? 0;
    if (c != _previewCalories ||
        p != _previewProtein ||
        cb != _previewCarbs ||
        f != _previewFat) {
      setState(() {
        _previewCalories = c;
        _previewProtein = p;
        _previewCarbs = cb;
        _previewFat = f;
      });
    }
  }

  int _computePresetCalories(_GoalPreset preset, _WeeklyPace pace) {
    final raw = switch (preset) {
      _GoalPreset.fatLoss => 2250 - pace.kcalDelta,
      _GoalPreset.maintain => 2000,
      _GoalPreset.leanGain => 2000 + (pace.kcalDelta * 0.65).round(),
    };
    return raw.clamp(1200, 6000).toInt();
  }

  ({int protein, int carbs, int fat}) _splitMacros(
    int calories,
    _GoalPreset preset,
  ) {
    final (pRatio, cRatio, fRatio) = switch (preset) {
      _GoalPreset.fatLoss => (0.34, 0.36, 0.30),
      _GoalPreset.maintain => (0.28, 0.44, 0.28),
      _GoalPreset.leanGain => (0.27, 0.48, 0.25),
    };
    final protein = ((calories * pRatio) / 4).round();
    final carbs = ((calories * cRatio) / 4).round();
    final fat = ((calories * fRatio) / 9).round();
    return (protein: protein, carbs: carbs, fat: fat);
  }

  void _applyPresetAndPace(_GoalPreset preset, _WeeklyPace pace) {
    final calories = _computePresetCalories(preset, pace);
    final macros = _splitMacros(calories, preset);
    setState(() {
      _selectedPreset = preset;
      _selectedPace = pace;
      _caloriesController.text = '$calories';
      _proteinController.text = '${macros.protein}';
      _carbsController.text = '${macros.carbs}';
      _fatController.text = '${macros.fat}';
    });
  }

  int? _computedTdee() {
    final age = int.tryParse(_ageController.text.trim());
    final height = double.tryParse(_heightController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());
    if (age == null ||
        age < 10 ||
        age > 120 ||
        height == null ||
        height < 80 ||
        height > 260 ||
        weight == null ||
        weight < 20 ||
        weight > 350) {
      return null;
    }
    return widget.viewModel.calculateTdee(
      age: age,
      heightCm: height,
      weightKg: weight,
      isMale: _isMale,
      activityMultiplier: _activityOptions[_activityIndex].multiplier,
    );
  }

  int? _computedTdeeTarget() {
    final tdee = _computedTdee();
    if (tdee == null) {
      return null;
    }
    final adjusted = switch (_selectedPreset) {
      _GoalPreset.fatLoss => tdee - _selectedPace.kcalDelta,
      _GoalPreset.maintain => tdee,
      _GoalPreset.leanGain => tdee + (_selectedPace.kcalDelta * 0.65).round(),
    };
    return adjusted.clamp(1200, 10000).toInt();
  }

  void _applyTdeeToTargets() {
    final target = _computedTdeeTarget();
    if (target == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter valid age, height, and weight values'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final macros = _splitMacros(target, _selectedPreset);
    setState(() {
      _caloriesController.text = '$target';
      _proteinController.text = '${macros.protein}';
      _carbsController.text = '${macros.carbs}';
      _fatController.text = '${macros.fat}';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Applied $target kcal target from TDEE'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveGoals() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final updated = UserGoals(
      dailyCalories: int.parse(_caloriesController.text.trim()),
      proteinGrams: int.parse(_proteinController.text.trim()),
      carbsGrams: int.parse(_carbsController.text.trim()),
      fatGrams: int.parse(_fatController.text.trim()),
      targetWeightKg: double.parse(_targetWeightController.text.trim()),
      waterGoalMl: int.parse(_waterGoalController.text.trim()),
    );

    await widget.viewModel.updateGoals(updated);
    if (!mounted) {
      return;
    }
    setState(() => _goalsSavedPulse = true);
    await _savePulseController.forward(from: 0);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (mounted) {
      setState(() => _goalsSavedPulse = false);
    }
  }

  DateTime? _parseDob(String raw) {
    final parts = raw.trim().split('/');
    if (parts.length != 3) {
      return null;
    }
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) {
      return null;
    }
    if (year < 1900 || year > DateTime.now().year) {
      return null;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final parsed = DateTime(year, month, day);
    if (parsed.year != year ||
        parsed.month != month ||
        parsed.day != day ||
        parsed.isAfter(DateTime.now())) {
      return null;
    }
    return parsed;
  }

  int? _previewAgeFromDob() {
    final dob = _parseDob(_dobController.text);
    if (dob == null) {
      return null;
    }
    final now = DateTime.now();
    var years = now.year - dob.year;
    final hadBirthday =
        now.month > dob.month || (now.month == dob.month && now.day >= dob.day);
    if (!hadBirthday) {
      years -= 1;
    }
    return years >= 0 ? years : null;
  }

  Future<void> _saveProfile() async {
    if (!(_profileFormKey.currentState?.validate() ?? false)) {
      return;
    }
    final name = _nameController.text.trim();
    final dob = _parseDob(_dobController.text);
    if (dob == null) {
      return;
    }
    final profile = UserProfile(name: name, birthDate: dob);
    await widget.viewModel.saveProfile(profile);
    if (!mounted) {
      return;
    }
    setState(() {
      _ageController.text = '${profile.age}';
      _profileSaved = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile updated'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (mounted) {
      setState(() => _profileSaved = false);
    }
  }

  Widget _stagger(int index, Widget child) {
    final start = (index * 0.1).clamp(0.0, 0.55).toDouble();
    final end = (start + 0.45).clamp(0.0, 1.0).toDouble();
    final animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (context, childWidget) {
        final t = animation.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - t)),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tdee = _computedTdee();
    final tdeeTarget = _computedTdeeTarget();
    final liveAge = _previewAgeFromDob();

    return Scaffold(
      appBar: AppBar(title: const Text('Goals')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        children: [
          _stagger(
            0,
            _buildPresetAndPaceCard(),
          ),
          const SizedBox(height: 14),
          _stagger(
            1,
            _buildTdeeCalculatorCard(tdee, tdeeTarget),
          ),
          const SizedBox(height: 14),
          _stagger(
            2,
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.pie_chart_outline_rounded,
                          size: 18,
                          color: AppColors.primaryLight,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Live Macro Split',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    MacroDonutChart(
                      proteinGrams: _previewProtein,
                      carbsGrams: _previewCarbs,
                      fatGrams: _previewFat,
                      dailyCalorieGoal: _previewCalories,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _stagger(
            3,
            _buildDailyTargetsCard(),
          ),
          const SizedBox(height: 14),
          _stagger(
            4,
            _buildProfileCard(liveAge),
          ),
          const SizedBox(height: 14),
          _stagger(
            5,
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.offline_pin_outlined,
                      color: AppColors.primaryLight,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'All meals, custom foods, favorites, water logs, profile, and weight history are stored locally on your device. Works completely offline.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetAndPaceCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quick Presets',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildPresetChip(
                  label: 'Fat Loss',
                  icon: Icons.local_fire_department_outlined,
                  preset: _GoalPreset.fatLoss,
                ),
                _buildPresetChip(
                  label: 'Maintain',
                  icon: Icons.balance_outlined,
                  preset: _GoalPreset.maintain,
                ),
                _buildPresetChip(
                  label: 'Lean Gain',
                  icon: Icons.trending_up_rounded,
                  preset: _GoalPreset.leanGain,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Weekly Pace',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _WeeklyPace.values.map((pace) {
                final selected = _selectedPace == pace;
                return ChoiceChip(
                  label: Text('${pace.label} (${pace.kgPerWeek} kg/wk)'),
                  selected: selected,
                  selectedColor: AppColors.primary.withAlpha(46),
                  backgroundColor: AppColors.backgroundMid,
                  side: BorderSide(
                    color: selected
                        ? AppColors.primary
                        : AppColors.borderDark,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? AppColors.primaryLight
                        : AppColors.textSecondary,
                  ),
                  onSelected: (_) => _applyPresetAndPace(_selectedPreset, pace),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetChip({
    required String label,
    required IconData icon,
    required _GoalPreset preset,
  }) {
    final selected = _selectedPreset == preset;
    final kcal = _computePresetCalories(preset, _selectedPace);
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? AppColors.emberGold : AppColors.textSecondary,
      ),
      label: Text('$label · $kcal'),
      selected: selected,
      selectedColor: AppColors.primary.withAlpha(56),
      backgroundColor: AppColors.backgroundMid,
      side: BorderSide(
        color: selected ? AppColors.primaryLight : AppColors.borderDark,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        color: selected ? AppColors.textPrimary : AppColors.textSecondary,
      ),
      onSelected: (_) => _applyPresetAndPace(preset, _selectedPace),
    );
  }

  Widget _buildTdeeCalculatorCard(int? tdee, int? tdeeTarget) {
    return Card(
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() {
              _calculatorExpanded = !_calculatorExpanded;
            }),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(32),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.calculate_outlined,
                      size: 18,
                      color: AppColors.primaryLight,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BMR / TDEE Smart Calculator',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Mifflin-St Jeor estimate using your profile age',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _calculatorExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 280),
            crossFadeState: _calculatorExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(color: AppColors.borderDark, height: 1),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ageController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Age (yrs)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _heightController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Height (cm)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _weightController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Weight (kg)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Male'),
                        selected: _isMale,
                        selectedColor: AppColors.primary.withAlpha(46),
                        backgroundColor: AppColors.backgroundMid,
                        onSelected: (_) => setState(() => _isMale = true),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Female'),
                        selected: !_isMale,
                        selectedColor: AppColors.primary.withAlpha(46),
                        backgroundColor: AppColors.backgroundMid,
                        onSelected: (_) => setState(() => _isMale = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Activity Level',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List<Widget>.generate(_activityOptions.length, (i) {
                      final option = _activityOptions[i];
                      final selected = _activityIndex == i;
                      return ChoiceChip(
                        label: Text(option.shortLabel),
                        selected: selected,
                        selectedColor: AppColors.primary.withAlpha(46),
                        backgroundColor: AppColors.backgroundMid,
                        side: BorderSide(
                          color: selected
                              ? AppColors.primary
                              : AppColors.borderDark,
                        ),
                        onSelected: (_) => setState(() => _activityIndex = i),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundMid,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primary.withAlpha(70),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tdee != null
                                    ? 'Maintenance: $tdee kcal'
                                    : 'Enter valid measurements',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tdeeTarget != null
                                    ? 'Suggested: $tdeeTarget kcal/day'
                                    : '—',
                                style: const TextStyle(
                                  fontSize: 17,
                                  color: AppColors.emberGold,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed:
                              tdeeTarget != null ? _applyTdeeToTargets : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary.withAlpha(40),
                            foregroundColor: AppColors.primaryLight,
                          ),
                          child: const Text(
                            'Apply to Targets',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyTargetsCard() {
    return Form(
      key: _formKey,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Daily Targets',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _caloriesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily Calories (kcal)',
                  prefixIcon: Icon(
                    Icons.local_fire_department_outlined,
                    color: AppColors.primaryLight,
                  ),
                ),
                validator: (v) {
                  final parsed = int.tryParse(v ?? '');
                  if (parsed == null || parsed < 800 || parsed > 10000) {
                    return 'Enter a value between 800 and 10,000';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _proteinController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Protein (g)',
                        prefixIcon: Icon(
                          Icons.fitness_center_outlined,
                          color: AppColors.protein,
                        ),
                      ),
                      validator: _validateMacro,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _carbsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Carbs (g)',
                        prefixIcon: Icon(
                          Icons.grain_outlined,
                          color: AppColors.carbs,
                        ),
                      ),
                      validator: _validateMacro,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _fatController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Fat (g)',
                        prefixIcon: Icon(
                          Icons.water_drop_outlined,
                          color: AppColors.fat,
                        ),
                      ),
                      validator: _validateMacro,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _targetWeightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Target Wt (kg)',
                        prefixIcon: Icon(Icons.flag_outlined),
                      ),
                      validator: (v) {
                        final parsed = double.tryParse(v ?? '');
                        if (parsed == null || parsed < 20 || parsed > 300) {
                          return '20–300 kg';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _waterGoalController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily Water Target (ml)',
                  prefixIcon: Icon(
                    Icons.local_drink_outlined,
                    color: AppColors.fat,
                  ),
                ),
                validator: (v) {
                  final parsed = int.tryParse(v ?? '');
                  if (parsed == null || parsed < 500 || parsed > 10000) {
                    return 'Enter a value between 500 and 10,000 ml';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              AnimatedBuilder(
                animation: _savePulseController,
                builder: (context, _) {
                  final pulse = _goalsSavedPulse
                      ? (1.0 + 0.03 * (1 - _savePulseController.value))
                      : 1.0;
                  return Transform.scale(
                    scale: pulse,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: _goalsSavedPulse
                            ? [
                                BoxShadow(
                                  color: AppColors.emberGold.withAlpha(110),
                                  blurRadius: 18,
                                  spreadRadius: 1,
                                ),
                              ]
                            : [
                                BoxShadow(
                                  color: AppColors.primary.withAlpha(64),
                                  blurRadius: 12,
                                ),
                              ],
                      ),
                      child: FilledButton(
                        onPressed: _saveGoals,
                        style: FilledButton.styleFrom(
                          backgroundColor: _goalsSavedPulse
                              ? AppColors.primaryDark
                              : AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          child: _goalsSavedPulse
                              ? const Row(
                                  key: ValueKey<String>('saved'),
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.emberGold,
                                      size: 20,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Saved!',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: AppColors.emberGold,
                                      ),
                                    ),
                                  ],
                                )
                              : const Text(
                                  'Save Goals',
                                  key: ValueKey<String>('save'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(int? liveAge) {
    return Form(
      key: _profileFormKey,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Local Profile',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (liveAge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(32),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.primary.withAlpha(90),
                        ),
                      ),
                      child: Text(
                        '$liveAge yrs',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryLight,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (v) {
                  if ((v ?? '').trim().isEmpty) {
                    return 'Enter your name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _dobController,
                keyboardType: TextInputType.datetime,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Date of Birth (DD/MM/YYYY)',
                  hintText: '15/06/1995',
                  prefixIcon: Icon(Icons.cake_outlined),
                ),
                validator: (v) {
                  if (_parseDob(v ?? '') == null) {
                    return 'Use valid DD/MM/YYYY format';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _saveProfile,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _profileSaved
                        ? AppColors.emberGold
                        : AppColors.primaryLight,
                    side: BorderSide(
                      color: _profileSaved
                          ? AppColors.emberGold
                          : AppColors.borderDark,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    _profileSaved
                        ? Icons.check_circle_outline_rounded
                        : Icons.save_outlined,
                    size: 18,
                  ),
                  label: Text(
                    _profileSaved ? 'Profile Saved' : 'Save Profile',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _validateMacro(String? value) {
    final parsed = int.tryParse(value ?? '');
    if (parsed == null || parsed < 0 || parsed > 1000) {
      return '0–1000g';
    }
    return null;
  }
}
