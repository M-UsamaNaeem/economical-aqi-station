import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'data/api_aqi_repository.dart';
import 'screens/home_shell.dart';
import 'state/aqi_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Start with Node.js + SQLite REST API.
  // To migrate to Firebase later, swap ApiAqiRepository() -> FirebaseAqiRepository().
  final repository = ApiAqiRepository();
  final controller = AqiController(repository: repository)..initialize();

  runApp(EconomicalAqiApp(controller: controller));
}

class EconomicalAqiApp extends StatelessWidget {
  final AqiController controller;

  const EconomicalAqiApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EcoAQI - Monitoring Station',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(),
      home: HomeShell(controller: controller),
    );
  }
}
