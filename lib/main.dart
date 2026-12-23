import 'package:calorie_track/data/repositories/calorie_repository.dart';
import 'package:calorie_track/data/services/local_storage_service.dart';
import 'package:calorie_track/ui/core/app_theme.dart';
import 'package:calorie_track/ui/features/home/view_models/calorie_view_model.dart';
import 'package:calorie_track/ui/features/home/views/app_shell.dart';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final storageService = LocalStorageService();
  final repository = CalorieRepository(storageService: storageService);
  final viewModel = CalorieViewModel(repository: repository)..initialize();

  runApp(CalorieTrackApp(viewModel: viewModel));
}

class CalorieTrackApp extends StatelessWidget {
  const CalorieTrackApp({super.key, required this.viewModel});

  final CalorieViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CalBurn',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: AppShell(viewModel: viewModel),
    );
  }
}
