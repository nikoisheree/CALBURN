# CalBurn

> **Own your Burn.**

An offline-first Flutter calorie, macro, hydration, and weight tracker with a **Dark Flame** UI, spark-ignition intro animation, and an interactive **8-step spotlight Guided Tour**.

## Features

- **Spark-Ignition Onboarding & Guided Tour**: 0% → 100% ring charge, spark drop, flame ignition burst, minimal offline setup (`Name` + `Age DD/MM/YYYY`), fire burn transition, and an 8-step interactive spotlight tour (replayable anytime via `?`).
- **Today Dashboard**: Daily Streak badge, animated Calorie Ring (breathing ember glow / red over-limit pulse), Protein/Carbs/Fat bars with goal-hit shimmer, compact **Water Tracker** (`+250ml` / `−250ml` droplets, dynamic target), Quick Add Favorites, smart meal budget hints, and *"Same as Yesterday"* one-tap copy.
- **Clean Meal Rows + Food Detail Sheet**: Tapping any meal row or **`More ›`** opens a detailed breakdown showing exact grams, `4/4/9` macro calories, `% of meal`, `% of daily goal`, live serving stepper, and delete.
- **45-Food Built-in Database**: Every item matches exact `round(4×Protein + 4×Carbs + 9×Fat)` calories and is synced 1:1 with [preview.html](preview.html). Includes live search, category/favorites filters, and custom food creation.
- **Progress Tab**: Interactive Weight Trend chart with tap/drag scrub tooltip, projected goal date, 7-day calorie bars, 28-day consistency heatmap, 7-day averages, and unlockable milestones.
- **Goals Tab**: Quick presets, weekly pace selector, built-in **BMR/TDEE Smart Calculator** (using your saved age), live macro split donut with mismatch warning, editable water goal, and local profile editor.
- **100% Offline**: Everything persists locally via `shared_preferences`. No account or internet connection required.

## Interactive Browser Preview

Open [preview.html](preview.html) directly in any browser to try the full Dark Flame experience without installing Flutter.

## Project Structure

```text
lib/
├── main.dart
├── data/
│   ├── seed/food_database.dart         # 45 foods (exact 4/4/9 kcal)
│   ├── services/local_storage_service.dart
│   └── repositories/calorie_repository.dart
├── domain/
│   └── models/
│       ├── food_item.dart
│       ├── meal_entry.dart
│       ├── user_goals.dart
│       ├── user_profile.dart
│       └── weight_entry.dart
└── ui/
    ├── core/
    │   ├── app_theme.dart              # Dark Flame Material 3 theme
    │   └── widgets/                    # CalorieRing, MacroBar, WaterTrackerCard, charts, MacroDonutChart
    └── features/
        ├── onboarding/views/           # OnboardingView & GuidedTourOverlay
        ├── home/                       # AppShell, DashboardView, CalorieViewModel
        ├── food_log/views/             # AddFoodSheet & FoodDetailSheet
        ├── progress/views/             # ProgressView
        └── goals/views/                # GoalsView
.github/workflows/flutter.yml           # Auto analyze, test & build Android APK
```

## Push to GitHub & Build Android APK

1. Create a new empty repository on GitHub (e.g. `calburn`).
2. From this folder, push your code:
   ```powershell
   git init
   git add .
   git commit -m "Initial CalBurn release"
   git branch -M main
   git remote add origin https://github.com/<YOUR_USERNAME>/calburn.git
   git push -u origin main
   ```
3. Go to your repo's **Actions** tab on GitHub — the workflow automatically runs `flutter analyze`, `flutter test`, and builds **`calburn-android-release-apk`** for you to download and install on Android!

## Local Flutter Setup (Optional)

If you later install the Flutter SDK locally:

```powershell
flutter create . --project-name calorie_track --platforms=android,ios
flutter pub get
flutter analyze
flutter test
flutter run
```
