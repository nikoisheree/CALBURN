class UserGoals {
  const UserGoals({
    required this.dailyCalories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.targetWeightKg,
    this.waterGoalMl = 2500,
  });

  final int dailyCalories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final double targetWeightKg;
  final int waterGoalMl;

  static const UserGoals defaults = UserGoals(
    dailyCalories: 2000,
    proteinGrams: 140,
    carbsGrams: 220,
    fatGrams: 62,
    targetWeightKg: 70.0,
    waterGoalMl: 2500,
  );

  UserGoals copyWith({
    int? dailyCalories,
    int? proteinGrams,
    int? carbsGrams,
    int? fatGrams,
    double? targetWeightKg,
    int? waterGoalMl,
  }) {
    return UserGoals(
      dailyCalories: dailyCalories ?? this.dailyCalories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      waterGoalMl: waterGoalMl ?? this.waterGoalMl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dailyCalories': dailyCalories,
      'proteinGrams': proteinGrams,
      'carbsGrams': carbsGrams,
      'fatGrams': fatGrams,
      'targetWeightKg': targetWeightKg,
      'waterGoalMl': waterGoalMl,
    };
  }

  factory UserGoals.fromJson(Map<String, dynamic> json) {
    return UserGoals(
      dailyCalories:
          (json['dailyCalories'] as num?)?.toInt() ?? defaults.dailyCalories,
      proteinGrams:
          (json['proteinGrams'] as num?)?.toInt() ?? defaults.proteinGrams,
      carbsGrams: (json['carbsGrams'] as num?)?.toInt() ?? defaults.carbsGrams,
      fatGrams: (json['fatGrams'] as num?)?.toInt() ?? defaults.fatGrams,
      targetWeightKg:
          (json['targetWeightKg'] as num?)?.toDouble() ??
          defaults.targetWeightKg,
      waterGoalMl:
          (json['waterGoalMl'] as num?)?.clamp(500, 10000).toInt() ??
          defaults.waterGoalMl,
    );
  }
}
