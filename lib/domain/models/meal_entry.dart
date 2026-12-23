enum MealType {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner'),
  snacks('Snacks');

  const MealType(this.label);
  final String label;

  static MealType fromName(String? value) {
    for (final meal in MealType.values) {
      if (meal.name == value) {
        return meal;
      }
    }
    return MealType.snacks;
  }
}

class MealEntry {
  const MealEntry({
    required this.id,
    required this.foodId,
    required this.name,
    required this.servingLabel,
    required this.servings,
    required this.caloriesPerServing,
    required this.proteinPerServing,
    required this.carbsPerServing,
    required this.fatPerServing,
    required this.mealType,
    required this.loggedAt,
  });

  final String id;
  final String foodId;
  final String name;
  final String servingLabel;
  final double servings;
  final int caloriesPerServing;
  final double proteinPerServing;
  final double carbsPerServing;
  final double fatPerServing;
  final MealType mealType;
  final DateTime loggedAt;

  int get totalCalories => (caloriesPerServing * servings).round();
  double get totalProtein => proteinPerServing * servings;
  double get totalCarbs => carbsPerServing * servings;
  double get totalFat => fatPerServing * servings;

  String get formattedDateKey => formatDateKey(loggedAt);

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  MealEntry copyWith({
    String? id,
    String? foodId,
    String? name,
    String? servingLabel,
    double? servings,
    int? caloriesPerServing,
    double? proteinPerServing,
    double? carbsPerServing,
    double? fatPerServing,
    MealType? mealType,
    DateTime? loggedAt,
  }) {
    return MealEntry(
      id: id ?? this.id,
      foodId: foodId ?? this.foodId,
      name: name ?? this.name,
      servingLabel: servingLabel ?? this.servingLabel,
      servings: servings ?? this.servings,
      caloriesPerServing: caloriesPerServing ?? this.caloriesPerServing,
      proteinPerServing: proteinPerServing ?? this.proteinPerServing,
      carbsPerServing: carbsPerServing ?? this.carbsPerServing,
      fatPerServing: fatPerServing ?? this.fatPerServing,
      mealType: mealType ?? this.mealType,
      loggedAt: loggedAt ?? this.loggedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'foodId': foodId,
      'name': name,
      'servingLabel': servingLabel,
      'servings': servings,
      'caloriesPerServing': caloriesPerServing,
      'proteinPerServing': proteinPerServing,
      'carbsPerServing': carbsPerServing,
      'fatPerServing': fatPerServing,
      'mealType': mealType.name,
      'loggedAt': loggedAt.toIso8601String(),
    };
  }

  factory MealEntry.fromJson(Map<String, dynamic> json) {
    return MealEntry(
      id: json['id'] as String? ?? '',
      foodId: json['foodId'] as String? ?? '',
      name: json['name'] as String? ?? 'Meal',
      servingLabel: json['servingLabel'] as String? ?? '1 serving',
      servings: (json['servings'] as num?)?.toDouble() ?? 1.0,
      caloriesPerServing: (json['caloriesPerServing'] as num?)?.toInt() ?? 0,
      proteinPerServing: (json['proteinPerServing'] as num?)?.toDouble() ?? 0,
      carbsPerServing: (json['carbsPerServing'] as num?)?.toDouble() ?? 0,
      fatPerServing: (json['fatPerServing'] as num?)?.toDouble() ?? 0,
      mealType: MealType.fromName(json['mealType'] as String?),
      loggedAt: DateTime.tryParse(json['loggedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
