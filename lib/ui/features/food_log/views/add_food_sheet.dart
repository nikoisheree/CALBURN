import 'package:calorie_track/domain/models/food_item.dart';
import 'package:calorie_track/domain/models/meal_entry.dart';
import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:calorie_track/ui/features/home/view_models/calorie_view_model.dart';
import 'package:flutter/material.dart';

Future<void> showAddFoodSheet({
  required BuildContext context,
  required CalorieViewModel viewModel,
  MealType initialMealType = MealType.breakfast,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceLight,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return _AddFoodSheetContent(
        viewModel: viewModel,
        initialMealType: initialMealType,
      );
    },
  );
}

class _AddFoodSheetContent extends StatefulWidget {
  const _AddFoodSheetContent({
    required this.viewModel,
    required this.initialMealType,
  });

  final CalorieViewModel viewModel;
  final MealType initialMealType;

  @override
  State<_AddFoodSheetContent> createState() => _AddFoodSheetContentState();
}

class _AddFoodSheetContentState extends State<_AddFoodSheetContent> {
  final TextEditingController _searchController = TextEditingController();
  late MealType _selectedMealType;
  FoodCategory _selectedCategory = FoodCategory.all;
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _selectedMealType = widget.initialMealType;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showLogConfirmation(FoodItem food) async {
    var servings = 1.0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final totalKcal = (food.calories * servings).round();
            final totalP = (food.proteinGrams * servings).toStringAsFixed(1);
            final totalC = (food.carbsGrams * servings).toStringAsFixed(1);
            final totalF = (food.fatGrams * servings).toStringAsFixed(1);

            return AlertDialog(
              title: Text(food.name),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Per serving: ${food.servingLabel}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.outlined(
                        onPressed: servings <= 0.5
                            ? null
                            : () => setDialogState(() => servings -= 0.5),
                        icon: const Icon(Icons.remove),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Text(
                          '${servings.toStringAsFixed(servings == servings.roundToDouble() ? 0 : 1)}x',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton.outlined(
                        onPressed: () =>
                            setDialogState(() => servings += 0.5),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [0.5, 1.0, 1.5, 2.0].map((preset) {
                      return ChoiceChip(
                        label: Text(
                          '${preset == preset.roundToDouble() ? preset.toInt() : preset}x',
                        ),
                        selected: servings == preset,
                        onSelected: (_) =>
                            setDialogState(() => servings = preset),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$totalKcal kcal  •  P ${totalP}g  C ${totalC}g  F ${totalF}g',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text('Add to ${_selectedMealType.label}'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true && mounted) {
      await widget.viewModel.logFood(
        food: food,
        mealType: _selectedMealType,
        servings: servings,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added ${food.name} to ${_selectedMealType.label}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _showCustomFoodDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final servingController = TextEditingController(text: '1 serving');
    final caloriesController = TextEditingController();
    final proteinController = TextEditingController(text: '0');
    final carbsController = TextEditingController(text: '0');
    final fatController = TextEditingController(text: '0');
    var selectedCategory = FoodCategory.snacks;
    var addToFavorites = true;

    final created = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create custom food'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Food name',
                          hintText: 'e.g. Homemade Curry',
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? 'Enter a food name'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: servingController,
                        decoration: const InputDecoration(
                          labelText: 'Serving size',
                          hintText: 'e.g. 1 bowl (250g)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: caloriesController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Calories (kcal)',
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value ?? '');
                          if (parsed == null || parsed < 0) {
                            return 'Enter valid calories';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: proteinController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Protein (g)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: carbsController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Carbs (g)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: fatController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Fat (g)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<FoodCategory>(
                        value: selectedCategory,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: FoodCategory.values
                            .where((cat) => cat != FoodCategory.all)
                            .map(
                              (cat) => DropdownMenuItem(
                                value: cat,
                                child: Text(cat.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => selectedCategory = value);
                          }
                        },
                      ),
                      const SizedBox(height: 6),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: addToFavorites,
                        onChanged: (value) => setDialogState(
                          () => addToFavorites = value ?? true,
                        ),
                        title: const Text('Save to Favorites'),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                    ],
                  ),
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
                  child: const Text('Save & Log'),
                ),
              ],
            );
          },
        );
      },
    );

    if (created == true) {
      final newFood = await widget.viewModel.addCustomFood(
        name: nameController.text,
        servingLabel: servingController.text,
        calories: int.parse(caloriesController.text.trim()),
        proteinGrams: double.tryParse(proteinController.text.trim()) ?? 0,
        carbsGrams: double.tryParse(carbsController.text.trim()) ?? 0,
        fatGrams: double.tryParse(fatController.text.trim()) ?? 0,
        category: selectedCategory,
        addToFavorites: addToFavorites,
      );
      await widget.viewModel.logFood(
        food: newFood,
        mealType: _selectedMealType,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Created and added ${newFood.name} to ${_selectedMealType.label}',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }

    nameController.dispose();
    servingController.dispose();
    caloriesController.dispose();
    proteinController.dispose();
    carbsController.dispose();
    fatController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      builder: (context, scrollController) {
        return ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final foods = widget.viewModel.searchFoods(
              query: _searchController.text,
              category: _selectedCategory,
              favoritesOnly: _favoritesOnly,
            );

            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Log Food',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _showCustomFoodDialog,
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Custom'),
                      ),
                    ],
                  ),
                ),
                // Meal type selector
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: MealType.values.map((mealType) {
                      final selected = mealType == _selectedMealType;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(mealType.label),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _selectedMealType = mealType),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                // Search field
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search foods (e.g. chicken, rice, banana)',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Favorites toggle + categories
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      FilterChip(
                        avatar: Icon(
                          _favoritesOnly
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 16,
                          color: _favoritesOnly
                              ? AppColors.carbs
                              : AppColors.textSecondary,
                        ),
                        label: const Text('Favorites'),
                        selected: _favoritesOnly,
                        onSelected: (selected) =>
                            setState(() => _favoritesOnly = selected),
                      ),
                      const SizedBox(width: 8),
                      ...FoodCategory.values.map((category) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(category.label),
                            selected: _selectedCategory == category,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = category),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: AppColors.borderLight),
                Expanded(
                  child: foods.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No matching foods found. Tap "Custom" to add your own!',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: foods.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final food = foods[index];
                            final isFav = widget.viewModel.isFavorite(food.id);
                            return Material(
                              color: AppColors.backgroundLight,
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => _showLogConfirmation(food),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    food.name,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 15,
                                                    ),
                                                  ),
                                                ),
                                                if (food.isCustom) ...[
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.primary
                                                          .withAlpha(32),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                    ),
                                                    child: const Text(
                                                      'Custom',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: AppColors
                                                            .primaryDark,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${food.servingLabel}  •  P ${food.proteinGrams.round()}g  C ${food.carbsGrams.round()}g  F ${food.fatGrams.round()}g',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '${food.calories}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const Text(
                                        ' kcal',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => widget.viewModel
                                            .toggleFavorite(food.id),
                                        icon: Icon(
                                          isFav
                                              ? Icons.star_rounded
                                              : Icons.star_outline_rounded,
                                          color: isFav
                                              ? AppColors.carbs
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
