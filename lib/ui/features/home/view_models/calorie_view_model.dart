import 'dart:collection';
import 'dart:math';

import 'package:calorie_track/data/repositories/calorie_repository.dart';
import 'package:calorie_track/data/seed/food_database.dart';
import 'package:calorie_track/domain/models/food_item.dart';
import 'package:calorie_track/domain/models/meal_entry.dart';
import 'package:calorie_track/domain/models/user_goals.dart';
import 'package:calorie_track/domain/models/user_profile.dart';
import 'package:calorie_track/domain/models/weight_entry.dart';
import 'package:flutter/foundation.dart';

class DailySummary {
  const DailySummary({
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
  });

  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
}

class CalorieViewModel extends ChangeNotifier {
  CalorieViewModel({required CalorieRepository repository})
    : _repository = repository;

  final CalorieRepository _repository;
  final Random _random = Random();

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  DateTime _selectedDate = _stripTime(DateTime.now());
  DateTime get selectedDate => _selectedDate;

  UserGoals _goals = UserGoals.defaults;
  UserGoals get goals => _goals;

  UserProfile? _profile;
  UserProfile? get profile => _profile;
  bool get hasProfile => _profile != null;

  bool _hasSeenTour = false;
  bool get hasSeenTour => _hasSeenTour;

  List<MealEntry> _meals = [];
  List<WeightEntry> _weights = [];
  List<FoodItem> _customFoods = [];
  Set<String> _favoriteFoodIds = Set<String>.from(kDefaultFavoriteIds);
  Map<String, int> _waterIntakeByDate = <String, int>{};

  static const int _maxWaterMl = 10000;

  UnmodifiableListView<MealEntry> get allMeals => UnmodifiableListView(_meals);
  UnmodifiableListView<WeightEntry> get weightEntries =>
      UnmodifiableListView(_weights);
  UnmodifiableListView<FoodItem> get customFoods =>
      UnmodifiableListView(_customFoods);
  UnmodifiableSetView<String> get favoriteFoodIds =>
      UnmodifiableSetView(_favoriteFoodIds);

  List<FoodItem> get allFoods => [..._customFoods, ...kSeedFoods];

  List<FoodItem> get favoriteFoods {
    return allFoods.where((food) => _favoriteFoodIds.contains(food.id)).toList();
  }

  List<MealEntry> get mealsForSelectedDate {
    final targetKey = MealEntry.formatDateKey(_selectedDate);
    return _meals.where((meal) => meal.formattedDateKey == targetKey).toList()
      ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
  }

  List<MealEntry> mealsForType(MealType type) {
    return mealsForSelectedDate.where((meal) => meal.mealType == type).toList();
  }

  int caloriesForMealType(MealType type) {
    return mealsForType(type).fold(0, (sum, entry) => sum + entry.totalCalories);
  }

  DailySummary get dailySummary {
    var calories = 0;
    var protein = 0.0;
    var carbs = 0.0;
    var fat = 0.0;
    for (final meal in mealsForSelectedDate) {
      calories += meal.totalCalories;
      protein += meal.totalProtein;
      carbs += meal.totalCarbs;
      fat += meal.totalFat;
    }
    return DailySummary(
      calories: calories,
      proteinGrams: protein,
      carbsGrams: carbs,
      fatGrams: fat,
    );
  }

  int get remainingCalories => _goals.dailyCalories - dailySummary.calories;

  int get waterGoalMl => _goals.waterGoalMl;

  int get waterMlForSelectedDate =>
      _waterIntakeByDate[MealEntry.formatDateKey(_selectedDate)] ?? 0;

  int get currentStreakDays {
    if (_meals.isEmpty) {
      return 0;
    }
    final loggedDateKeys = <String>{
      for (final meal in _meals) meal.formattedDateKey,
    };
    final today = _stripTime(DateTime.now());
    var cursor = loggedDateKeys.contains(MealEntry.formatDateKey(today))
        ? today
        : DateTime(today.year, today.month, today.day - 1);
    var streak = 0;
    while (loggedDateKeys.contains(MealEntry.formatDateKey(cursor))) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  int suggestedBudgetForMeal(MealType type) {
    final remaining = remainingCalories;
    if (remaining <= 0) {
      return 0;
    }
    final unloggedTypes = MealType.values
        .where((mealType) => mealsForType(mealType).isEmpty)
        .toList();
    if (unloggedTypes.isEmpty || !unloggedTypes.contains(type)) {
      return 0;
    }
    return remaining ~/ unloggedTypes.length;
  }

  List<MealEntry> yesterdayMealsForType(MealType type) {
    final yesterday = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day - 1,
    );
    final targetKey = MealEntry.formatDateKey(yesterday);
    return _meals
        .where(
          (meal) =>
              meal.formattedDateKey == targetKey && meal.mealType == type,
        )
        .toList()
      ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
  }

  bool get isSelectedDateToday {
    final now = DateTime.now();
    return _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;
  }

  WeightEntry? get latestWeight => _weights.isEmpty ? null : _weights.last;

  double? get weightDeltaKg {
    if (_weights.length < 2) {
      return null;
    }
    return _weights.last.weightKg - _weights.first.weightKg;
  }

  /// Linear-regression weight change slope in kg/week, or null if < 2 entries
  /// or less than 12 hours separate the first and last recorded weigh-ins.
  double? get weeklyWeightChangeKg {
    if (_weights.length < 2) {
      return null;
    }
    final firstTime = _weights.first.recordedAt;
    final lastTime = _weights.last.recordedAt;
    final totalSpanDays = lastTime.difference(firstTime).inSeconds / 86400.0;
    if (totalSpanDays < 0.5) {
      return null;
    }
    var sumX = 0.0;
    var sumY = 0.0;
    var sumXX = 0.0;
    var sumXY = 0.0;
    final n = _weights.length.toDouble();
    for (final entry in _weights) {
      final x = entry.recordedAt.difference(firstTime).inSeconds / 86400.0;
      final y = entry.weightKg;
      sumX += x;
      sumY += y;
      sumXX += x * x;
      sumXY += x * y;
    }
    final denominator = n * sumXX - sumX * sumX;
    if (denominator.abs() < 1e-9) {
      return null;
    }
    final slopePerDay = (n * sumXY - sumX * sumY) / denominator;
    return double.parse((slopePerDay * 7.0).toStringAsFixed(2));
  }

  /// Projected date when the trend reaches [UserGoals.targetWeightKg], or null
  /// if fewer than 2 entries exist, the trend is flat, or moving away.
  DateTime? get projectedGoalDate {
    final latest = latestWeight;
    final weeklySlope = weeklyWeightChangeKg;
    if (latest == null || weeklySlope == null) {
      return null;
    }
    final remainingKg = _goals.targetWeightKg - latest.weightKg;
    if (remainingKg.abs() < 0.1) {
      return _stripTime(DateTime.now());
    }
    final slopePerDay = weeklySlope / 7.0;
    if (slopePerDay.abs() < 0.005 || remainingKg * slopePerDay <= 0) {
      return null;
    }
    final daysNeeded = (remainingKg / slopePerDay).ceil();
    if (daysNeeded <= 0 || daysNeeded > 3650) {
      return null;
    }
    final today = _stripTime(DateTime.now());
    return DateTime(today.year, today.month, today.day + daysNeeded);
  }

  /// 28-day consistency scores (oldest -> today):
  /// `0` = no logs, `1` = logged, `2` = logged & <= dailyCalories * 1.05.
  List<int> get last28DaysConsistency {
    final today = _stripTime(DateTime.now());
    final totalsByKey = <String, int>{};
    for (final meal in _meals) {
      totalsByKey[meal.formattedDateKey] =
          (totalsByKey[meal.formattedDateKey] ?? 0) + meal.totalCalories;
    }
    final goalCeiling = _goals.dailyCalories * 1.05;
    return List<int>.generate(28, (index) {
      final date = DateTime(today.year, today.month, today.day - (27 - index));
      final key = MealEntry.formatDateKey(date);
      final total = totalsByKey[key];
      if (total == null) {
        return 0;
      }
      return total <= goalCeiling ? 2 : 1;
    });
  }

  /// Average daily protein (g) over logged days in the last 7 days ending today.
  double get avg7DayProtein => _avg7DayMacro((meal) => meal.totalProtein);

  /// Average daily carbs (g) over logged days in the last 7 days ending today.
  double get avg7DayCarbs => _avg7DayMacro((meal) => meal.totalCarbs);

  /// Average daily fat (g) over logged days in the last 7 days ending today.
  double get avg7DayFat => _avg7DayMacro((meal) => meal.totalFat);

  /// Average daily water (ml) over days with logged water in the last 7 days.
  double get avg7DayWaterMl {
    final today = _stripTime(DateTime.now());
    var sum = 0;
    var daysWithData = 0;
    for (var i = 0; i < 7; i++) {
      final key = MealEntry.formatDateKey(
        DateTime(today.year, today.month, today.day - i),
      );
      final ml = _waterIntakeByDate[key];
      if (ml != null && ml > 0) {
        sum += ml;
        daysWithData++;
      }
    }
    if (daysWithData == 0) {
      return 0.0;
    }
    return sum / daysWithData;
  }

  List<({String id, String label, bool unlocked})> get milestones {
    final streak = currentStreakDays;
    final delta = weightDeltaKg;
    final targetWater = waterGoalMl;
    final hitWaterGoal =
        targetWater > 0 &&
        _waterIntakeByDate.values.any((ml) => ml >= targetWater);
    return <({String id, String label, bool unlocked})>[
      (id: 'first_log', label: 'First Log', unlocked: _meals.isNotEmpty),
      (id: 'streak_3', label: '3-Day Streak', unlocked: streak >= 3),
      (id: 'streak_7', label: '7-Day Streak', unlocked: streak >= 7),
      (
        id: 'kg_down_1',
        label: '1 kg Down',
        unlocked: delta != null && delta <= -1.0,
      ),
      (id: 'hydration_hero', label: 'Hydration Hero', unlocked: hitWaterGoal),
    ];
  }

  /// Calculates Total Daily Energy Expenditure using Mifflin-St Jeor equation.
  int calculateTdee({
    required int age,
    required double heightCm,
    required double weightKg,
    required bool isMale,
    required double activityMultiplier,
  }) {
    final bmr = isMale
        ? (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * age) + 5.0
        : (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * age) - 161.0;
    return (bmr * activityMultiplier).round().clamp(1000, 10000).toInt();
  }

  double _avg7DayMacro(double Function(MealEntry meal) selector) {
    final today = _stripTime(DateTime.now());
    final totalsByKey = <String, double>{};
    final allowedKeys = <String>{
      for (var i = 0; i < 7; i++)
        MealEntry.formatDateKey(
          DateTime(today.year, today.month, today.day - i),
        ),
    };
    for (final meal in _meals) {
      if (allowedKeys.contains(meal.formattedDateKey)) {
        totalsByKey[meal.formattedDateKey] =
            (totalsByKey[meal.formattedDateKey] ?? 0.0) + selector(meal);
      }
    }
    if (totalsByKey.isEmpty) {
      return 0.0;
    }
    var sum = 0.0;
    for (final value in totalsByKey.values) {
      sum += value;
    }
    return sum / totalsByKey.length;
  }

  /// Returns daily calorie totals for the last 7 days ending on today.
  List<MapEntry<DateTime, int>> get lastSevenDaysCalories {
    final today = _stripTime(DateTime.now());
    final totalsByKey = <String, int>{};
    for (final meal in _meals) {
      totalsByKey[meal.formattedDateKey] =
          (totalsByKey[meal.formattedDateKey] ?? 0) + meal.totalCalories;
    }
    return List.generate(7, (index) {
      final date = today.subtract(Duration(days: 6 - index));
      final key = MealEntry.formatDateKey(date);
      return MapEntry(date, totalsByKey[key] ?? 0);
    });
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    final results = await Future.wait<Object?>([
      _repository.loadGoals(),
      _repository.loadMeals(),
      _repository.loadWeights(),
      _repository.loadCustomFoods(),
      _repository.loadFavoriteFoodIds(),
      _repository.loadProfile(),
      _repository.loadWaterIntake(),
      _repository.loadHasSeenTour(),
    ]);

    _goals = results[0] as UserGoals;
    _meals = results[1] as List<MealEntry>;
    _weights = results[2] as List<WeightEntry>;
    _customFoods = results[3] as List<FoodItem>;
    _favoriteFoodIds = results[4] as Set<String>;
    _profile = results[5] as UserProfile?;
    _waterIntakeByDate = results[6] as Map<String, int>;
    _hasSeenTour = results[7] as bool;

    _isLoading = false;
    notifyListeners();
  }

  Future<void> saveProfile(UserProfile profile) async {
    _profile = profile;
    notifyListeners();
    await _repository.saveProfile(profile);
  }

  Future<void> completeTour() async {
    _hasSeenTour = true;
    notifyListeners();
    await _repository.saveHasSeenTour(true);
  }

  Future<void> resetTour() async {
    _hasSeenTour = false;
    notifyListeners();
    await _repository.saveHasSeenTour(false);
  }

  void selectDate(DateTime date) {
    _selectedDate = _stripTime(date);
    notifyListeners();
  }

  void shiftDateByDays(int days) {
    _selectedDate = _stripTime(_selectedDate.add(Duration(days: days)));
    notifyListeners();
  }

  void jumpToToday() {
    _selectedDate = _stripTime(DateTime.now());
    notifyListeners();
  }

  bool isFavorite(String foodId) => _favoriteFoodIds.contains(foodId);

  Future<void> toggleFavorite(String foodId) async {
    final updated = Set<String>.from(_favoriteFoodIds);
    if (!updated.remove(foodId)) {
      updated.add(foodId);
    }
    _favoriteFoodIds = updated;
    notifyListeners();
    await _repository.saveFavoriteFoodIds(_favoriteFoodIds);
  }

  Future<void> logFood({
    required FoodItem food,
    required MealType mealType,
    double servings = 1.0,
    DateTime? date,
  }) async {
    final targetDate = date ?? _selectedDate;
    final now = DateTime.now();
    final loggedAt = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      now.hour,
      now.minute,
      now.second,
    );

    final entry = MealEntry(
      id: _generateId('meal'),
      foodId: food.id,
      name: food.name,
      servingLabel: food.servingLabel,
      servings: servings,
      caloriesPerServing: food.calories,
      proteinPerServing: food.proteinGrams,
      carbsPerServing: food.carbsGrams,
      fatPerServing: food.fatGrams,
      mealType: mealType,
      loggedAt: loggedAt,
    );

    _meals = [..._meals, entry];
    notifyListeners();
    await _repository.saveMeals(_meals);
  }

  Future<void> updateMealServings(String entryId, double servings) async {
    if (servings <= 0) {
      await deleteMealEntry(entryId);
      return;
    }
    _meals = _meals.map((meal) {
      if (meal.id == entryId) {
        return meal.copyWith(servings: servings);
      }
      return meal;
    }).toList();
    notifyListeners();
    await _repository.saveMeals(_meals);
  }

  Future<void> deleteMealEntry(String entryId) async {
    _meals = _meals.where((meal) => meal.id != entryId).toList();
    notifyListeners();
    await _repository.saveMeals(_meals);
  }

  Future<void> addWater([int ml = 250]) async {
    final key = MealEntry.formatDateKey(_selectedDate);
    final updated = ((_waterIntakeByDate[key] ?? 0) + ml)
        .clamp(0, _maxWaterMl)
        .toInt();
    _waterIntakeByDate = <String, int>{
      ..._waterIntakeByDate,
      key: updated,
    };
    notifyListeners();
    await _repository.saveWaterIntake(_waterIntakeByDate);
  }

  Future<void> removeWater([int ml = 250]) async {
    final key = MealEntry.formatDateKey(_selectedDate);
    final updated = ((_waterIntakeByDate[key] ?? 0) - ml)
        .clamp(0, _maxWaterMl)
        .toInt();
    _waterIntakeByDate = <String, int>{
      ..._waterIntakeByDate,
      key: updated,
    };
    notifyListeners();
    await _repository.saveWaterIntake(_waterIntakeByDate);
  }

  Future<void> copyMealFromYesterday(MealType type) async {
    final sourceEntries = yesterdayMealsForType(type);
    if (sourceEntries.isEmpty) {
      return;
    }
    final now = DateTime.now();
    final loggedAt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      now.hour,
      now.minute,
      now.second,
    );
    final clones = sourceEntries
        .map(
          (entry) => entry.copyWith(
            id: _generateId('meal'),
            loggedAt: loggedAt,
          ),
        )
        .toList();
    _meals = [..._meals, ...clones];
    notifyListeners();
    await _repository.saveMeals(_meals);
  }

  Future<FoodItem> addCustomFood({
    required String name,
    required String servingLabel,
    required int calories,
    required double proteinGrams,
    required double carbsGrams,
    required double fatGrams,
    required FoodCategory category,
    bool addToFavorites = true,
  }) async {
    final food = FoodItem(
      id: _generateId('custom'),
      name: name.trim(),
      servingLabel: servingLabel.trim().isEmpty
          ? '1 serving'
          : servingLabel.trim(),
      calories: calories,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
      category: category == FoodCategory.all ? FoodCategory.snacks : category,
      isCustom: true,
    );

    _customFoods = [food, ..._customFoods];
    if (addToFavorites) {
      _favoriteFoodIds = {..._favoriteFoodIds, food.id};
    }
    notifyListeners();

    await Future.wait([
      _repository.saveCustomFoods(_customFoods),
      if (addToFavorites) _repository.saveFavoriteFoodIds(_favoriteFoodIds),
    ]);

    return food;
  }

  Future<void> deleteCustomFood(String foodId) async {
    _customFoods = _customFoods.where((food) => food.id != foodId).toList();
    _favoriteFoodIds = Set<String>.from(_favoriteFoodIds)..remove(foodId);
    notifyListeners();
    await Future.wait([
      _repository.saveCustomFoods(_customFoods),
      _repository.saveFavoriteFoodIds(_favoriteFoodIds),
    ]);
  }

  Future<void> logWeight({
    required double weightKg,
    DateTime? recordedAt,
    String? note,
  }) async {
    final entry = WeightEntry(
      id: _generateId('weight'),
      weightKg: double.parse(weightKg.toStringAsFixed(1)),
      recordedAt: recordedAt ?? DateTime.now(),
      note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
    );

    _weights = [..._weights, entry]
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    notifyListeners();
    await _repository.saveWeights(_weights);
  }

  Future<void> deleteWeightEntry(String entryId) async {
    _weights = _weights.where((entry) => entry.id != entryId).toList();
    notifyListeners();
    await _repository.saveWeights(_weights);
  }

  Future<void> updateGoals(UserGoals newGoals) async {
    _goals = newGoals;
    notifyListeners();
    await _repository.saveGoals(_goals);
  }

  List<FoodItem> searchFoods({
    required String query,
    FoodCategory category = FoodCategory.all,
    bool favoritesOnly = false,
  }) {
    final normalized = query.trim().toLowerCase();
    return allFoods.where((food) {
      if (favoritesOnly && !_favoriteFoodIds.contains(food.id)) {
        return false;
      }
      if (category != FoodCategory.all && food.category != category) {
        return false;
      }
      if (normalized.isEmpty) {
        return true;
      }
      return food.name.toLowerCase().contains(normalized) ||
          food.category.label.toLowerCase().contains(normalized);
    }).toList();
  }

  String _generateId(String prefix) {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final suffix = _random.nextInt(9999).toString().padLeft(4, '0');
    return '${prefix}_${timestamp}_$suffix';
  }

  static DateTime _stripTime(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
}
