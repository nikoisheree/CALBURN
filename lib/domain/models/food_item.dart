enum FoodCategory {
  all('All'),
  breakfast('Breakfast'),
  protein('Protein'),
  carbs('Carbs & Grains'),
  produce('Fruits & Veggies'),
  snacks('Dairy & Snacks'),
  drinks('Drinks');

  const FoodCategory(this.label);
  final String label;

  static FoodCategory fromName(String? value) {
    for (final category in FoodCategory.values) {
      if (category.name == value) {
        return category;
      }
    }
    return FoodCategory.snacks;
  }
}

class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    required this.servingLabel,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.category,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String servingLabel;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final FoodCategory category;
  final bool isCustom;

  FoodItem copyWith({
    String? id,
    String? name,
    String? servingLabel,
    int? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatGrams,
    FoodCategory? category,
    bool? isCustom,
  }) {
    return FoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      servingLabel: servingLabel ?? this.servingLabel,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      category: category ?? this.category,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'servingLabel': servingLabel,
      'calories': calories,
      'proteinGrams': proteinGrams,
      'carbsGrams': carbsGrams,
      'fatGrams': fatGrams,
      'category': category.name,
      'isCustom': isCustom,
    };
  }

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Food item',
      servingLabel: json['servingLabel'] as String? ?? '1 serving',
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      proteinGrams: (json['proteinGrams'] as num?)?.toDouble() ?? 0,
      carbsGrams: (json['carbsGrams'] as num?)?.toDouble() ?? 0,
      fatGrams: (json['fatGrams'] as num?)?.toDouble() ?? 0,
      category: FoodCategory.fromName(json['category'] as String?),
      isCustom: json['isCustom'] as bool? ?? false,
    );
  }
}
