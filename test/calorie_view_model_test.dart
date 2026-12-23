import 'package:calorie_track/data/repositories/calorie_repository.dart';
import 'package:calorie_track/data/services/local_storage_service.dart';
import 'package:calorie_track/domain/models/food_item.dart';
import 'package:calorie_track/domain/models/meal_entry.dart';
import 'package:calorie_track/domain/models/user_goals.dart';
import 'package:calorie_track/ui/features/home/view_models/calorie_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  CalorieViewModel createViewModel() {
    final storage = LocalStorageService();
    final repo = CalorieRepository(storageService: storage);
    return CalorieViewModel(repository: repo);
  }

  test('initializes with default goals and seeded foods', () async {
    final vm = createViewModel();
    await vm.initialize();

    expect(vm.isLoading, isFalse);
    expect(vm.goals.dailyCalories, UserGoals.defaults.dailyCalories);
    expect(vm.allFoods.length, greaterThanOrEqualTo(40));
    expect(vm.favoriteFoods, isNotEmpty);
  });

  test('logs meals, computes totals, and deletes entries', () async {
    final vm = createViewModel();
    await vm.initialize();

    final chicken = vm.allFoods.firstWhere(
      (f) => f.id == 'food_chicken_breast',
    );
    await vm.logFood(food: chicken, mealType: MealType.lunch, servings: 1.5);

    expect(vm.mealsForType(MealType.lunch).length, 1);
    expect(vm.dailySummary.calories, (chicken.calories * 1.5).round());
    expect(vm.remainingCalories, vm.goals.dailyCalories - vm.dailySummary.calories);

    final entryId = vm.mealsForType(MealType.lunch).first.id;
    await vm.deleteMealEntry(entryId);

    expect(vm.dailySummary.calories, 0);
  });

  test('adds custom food and toggles favorite', () async {
    final vm = createViewModel();
    await vm.initialize();

    final custom = await vm.addCustomFood(
      name: 'Homemade Smoothie',
      servingLabel: '1 glass',
      calories: 250,
      proteinGrams: 18,
      carbsGrams: 30,
      fatGrams: 6,
      category: FoodCategory.drinks,
      addToFavorites: true,
    );

    expect(vm.isFavorite(custom.id), isTrue);
    expect(vm.searchFoods(query: 'homemade').map((f) => f.id), contains(custom.id));

    await vm.toggleFavorite(custom.id);
    expect(vm.isFavorite(custom.id), isFalse);
  });

  test('tracks weight entries and computes delta', () async {
    final vm = createViewModel();
    await vm.initialize();

    await vm.logWeight(
      weightKg: 75.0,
      recordedAt: DateTime.now().subtract(const Duration(days: 7)),
    );
    await vm.logWeight(
      weightKg: 73.8,
      recordedAt: DateTime.now(),
    );

    expect(vm.weightEntries.length, 2);
    expect(vm.latestWeight?.weightKg, 73.8);
    expect(vm.weightDeltaKg, closeTo(-1.2, 0.01));
  });
}
