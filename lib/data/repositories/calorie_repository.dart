import 'package:calorie_track/data/seed/food_database.dart';
import 'package:calorie_track/data/services/local_storage_service.dart';
import 'package:calorie_track/domain/models/food_item.dart';
import 'package:calorie_track/domain/models/meal_entry.dart';
import 'package:calorie_track/domain/models/user_goals.dart';
import 'package:calorie_track/domain/models/user_profile.dart';
import 'package:calorie_track/domain/models/weight_entry.dart';

class CalorieRepository {
  CalorieRepository({required LocalStorageService storageService})
    : _storage = storageService;

  final LocalStorageService _storage;

  static const String _goalsKey = 'calorie_track_goals_v1';
  static const String _mealsKey = 'calorie_track_meals_v1';
  static const String _weightsKey = 'calorie_track_weights_v1';
  static const String _customFoodsKey = 'calorie_track_custom_foods_v1';
  static const String _favoritesKey = 'calorie_track_favorites_v1';
  static const String _profileKey = 'calburn_profile_v1';
  static const String _waterIntakeKey = 'calorie_track_water_intake_v1';
  static const String _tourKey = 'calburn_tour_v1';

  Future<UserProfile?> loadProfile() async {
    final map = await _storage.readJsonMap(_profileKey);
    if (map == null) {
      return null;
    }
    final profile = UserProfile.fromJson(map);
    return profile.name.trim().isEmpty ? null : profile;
  }

  Future<void> saveProfile(UserProfile profile) {
    return _storage.writeJsonMap(_profileKey, profile.toJson());
  }

  Future<UserGoals> loadGoals() async {
    final map = await _storage.readJsonMap(_goalsKey);
    if (map == null) {
      return UserGoals.defaults;
    }
    return UserGoals.fromJson(map);
  }

  Future<void> saveGoals(UserGoals goals) {
    return _storage.writeJsonMap(_goalsKey, goals.toJson());
  }

  Future<List<MealEntry>> loadMeals() async {
    final list = await _storage.readJsonList(_mealsKey);
    return list.map(MealEntry.fromJson).toList()
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
  }

  Future<void> saveMeals(List<MealEntry> meals) {
    return _storage.writeJsonList(
      _mealsKey,
      meals.map((meal) => meal.toJson()).toList(),
    );
  }

  Future<List<WeightEntry>> loadWeights() async {
    final list = await _storage.readJsonList(_weightsKey);
    return list.map(WeightEntry.fromJson).toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  }

  Future<void> saveWeights(List<WeightEntry> entries) {
    return _storage.writeJsonList(
      _weightsKey,
      entries.map((entry) => entry.toJson()).toList(),
    );
  }

  Future<List<FoodItem>> loadCustomFoods() async {
    final list = await _storage.readJsonList(_customFoodsKey);
    return list.map(FoodItem.fromJson).toList();
  }

  Future<void> saveCustomFoods(List<FoodItem> foods) {
    return _storage.writeJsonList(
      _customFoodsKey,
      foods.map((food) => food.toJson()).toList(),
    );
  }

  Future<Set<String>> loadFavoriteFoodIds() async {
    final list = await _storage.readStringList(_favoritesKey);
    if (list == null) {
      return Set<String>.from(kDefaultFavoriteIds);
    }
    return Set<String>.from(list);
  }

  Future<void> saveFavoriteFoodIds(Set<String> ids) {
    return _storage.writeStringList(_favoritesKey, ids.toList());
  }

  Future<Map<String, int>> loadWaterIntake() async {
    final map = await _storage.readJsonMap(_waterIntakeKey);
    if (map == null) {
      return <String, int>{};
    }
    final result = <String, int>{};
    for (final entry in map.entries) {
      final value = entry.value;
      if (value is num) {
        result[entry.key] = value.clamp(0, 10000).toInt();
      }
    }
    return result;
  }

  Future<void> saveWaterIntake(Map<String, int> data) {
    return _storage.writeJsonMap(_waterIntakeKey, data);
  }

  Future<bool> loadHasSeenTour() async {
    final map = await _storage.readJsonMap(_tourKey);
    if (map == null) {
      return false;
    }
    return map['seen'] == true;
  }

  Future<void> saveHasSeenTour(bool value) {
    return _storage.writeJsonMap(_tourKey, <String, dynamic>{'seen': value});
  }
}
