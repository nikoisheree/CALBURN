import 'package:calorie_track/domain/models/meal_entry.dart';
import 'package:calorie_track/ui/features/food_log/views/add_food_sheet.dart';
import 'package:calorie_track/ui/features/goals/views/goals_view.dart';
import 'package:calorie_track/ui/features/home/view_models/calorie_view_model.dart';
import 'package:calorie_track/ui/features/home/views/dashboard_view.dart';
import 'package:calorie_track/ui/features/onboarding/views/guided_tour_overlay.dart';
import 'package:calorie_track/ui/features/onboarding/views/onboarding_view.dart';
import 'package:calorie_track/ui/features/progress/views/progress_view.dart';
import 'package:flutter/material.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.viewModel});

  final CalorieViewModel viewModel;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  final GlobalKey _streakKey = GlobalKey();
  final GlobalKey _heroKey = GlobalKey();
  final GlobalKey _waterKey = GlobalKey();
  final GlobalKey _quickAddKey = GlobalKey();
  final GlobalKey _mealsKey = GlobalKey();
  final GlobalKey _fabKey = GlobalKey();
  final GlobalKey _progressNavKey = GlobalKey();
  final GlobalKey _goalsNavKey = GlobalKey();

  List<TourStep> _buildTourSteps() {
    return [
      TourStep(
        title: 'Daily Streak Badge',
        description:
            'Your glowing flame badge counts consecutive days with logged meals. Tap the help icon anytime to replay this guide.',
        targetKey: _streakKey,
        tabIndex: 0,
        icon: Icons.local_fire_department_rounded,
      ),
      TourStep(
        title: 'Calorie Ring & Macros',
        description:
            'Track remaining kcal in real time with Protein, Carbs, and Fat bars. Bars shimmer when you hit your daily goal.',
        targetKey: _heroKey,
        tabIndex: 0,
        icon: Icons.pie_chart_rounded,
      ),
      TourStep(
        title: 'Hydration Tracker',
        description:
            'Tap +250 or -250 ml to log water and fill all 8 droplet pills toward your daily hydration target.',
        targetKey: _waterKey,
        tabIndex: 0,
        icon: Icons.water_drop_rounded,
      ),
      TourStep(
        title: 'Quick Add Favorites',
        description:
            'Star your go-to foods when logging and they appear here for one-tap tracking.',
        targetKey: _quickAddKey,
        tabIndex: 0,
        icon: Icons.bolt_rounded,
      ),
      TourStep(
        title: 'Meals & Full Macro Details',
        description:
            'Tap + to log foods, use "Same as yesterday" to copy previous meals, or tap any item / "More ›" to open full macro details.',
        targetKey: _mealsKey,
        tabIndex: 0,
        icon: Icons.restaurant_menu_rounded,
      ),
      TourStep(
        title: 'Log Food Button',
        description:
            'Search 45 built-in foods with exact 4/4/9 calorie math, pick servings, favorite items, or create custom foods.',
        targetKey: _fabKey,
        tabIndex: 0,
        icon: Icons.add_circle_outline_rounded,
      ),
      TourStep(
        title: 'Progress & Analytics',
        description:
            'Explore your interactive weight trend tooltip, projected goal date, 28-day consistency heatmap, averages, and milestones.',
        targetKey: _progressNavKey,
        tabIndex: 1,
        icon: Icons.insights_rounded,
      ),
      TourStep(
        title: 'Goals & Smart Calculator',
        description:
            'Switch presets, pick your weekly pace, calculate BMR/TDEE from your profile, customize water target, and preview your macro donut.',
        targetKey: _goalsNavKey,
        tabIndex: 2,
        icon: Icons.flag_rounded,
      ),
    ];
  }

  void _replayGuide() {
    setState(() => _selectedIndex = 0);
    widget.viewModel.resetTour();
  }

  void _completeTour() {
    setState(() => _selectedIndex = 0);
    widget.viewModel.completeTour();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        if (widget.viewModel.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!widget.viewModel.hasProfile) {
          return OnboardingView(
            onComplete: widget.viewModel.saveProfile,
          );
        }

        final pages = [
          DashboardView(
            viewModel: widget.viewModel,
            streakKey: _streakKey,
            heroKey: _heroKey,
            waterKey: _waterKey,
            quickAddKey: _quickAddKey,
            mealsKey: _mealsKey,
            onReplayGuide: _replayGuide,
          ),
          ProgressView(viewModel: widget.viewModel),
          GoalsView(viewModel: widget.viewModel),
        ];

        final showTour = !widget.viewModel.hasSeenTour;

        return Stack(
          children: [
            Scaffold(
              body: IndexedStack(index: _selectedIndex, children: pages),
              floatingActionButton: _selectedIndex == 0
                  ? FloatingActionButton.extended(
                      key: _fabKey,
                      onPressed: () => showAddFoodSheet(
                        context: context,
                        viewModel: widget.viewModel,
                        initialMealType: MealType.breakfast,
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(
                        'Log Food',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    )
                  : null,
              bottomNavigationBar: NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) =>
                    setState(() => _selectedIndex = index),
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.pie_chart_outline_rounded),
                    selectedIcon: Icon(Icons.pie_chart_rounded),
                    label: 'Today',
                  ),
                  NavigationDestination(
                    key: _progressNavKey,
                    icon: const Icon(Icons.show_chart_rounded),
                    selectedIcon: const Icon(Icons.insights_rounded),
                    label: 'Progress',
                  ),
                  NavigationDestination(
                    key: _goalsNavKey,
                    icon: const Icon(Icons.flag_outlined),
                    selectedIcon: const Icon(Icons.flag_rounded),
                    label: 'Goals',
                  ),
                ],
              ),
            ),
            if (showTour)
              GuidedTourOverlay(
                steps: _buildTourSteps(),
                onTabChanged: (index) {
                  if (_selectedIndex != index) {
                    setState(() => _selectedIndex = index);
                  }
                },
                onComplete: _completeTour,
              ),
          ],
        );
      },
    );
  }
}
