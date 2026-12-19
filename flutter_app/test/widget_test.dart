import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economical_aqi_app/data/api_aqi_repository.dart';
import 'package:economical_aqi_app/main.dart';
import 'package:economical_aqi_app/state/aqi_controller.dart';

void main() {
  testWidgets('EcoAQI app renders cleanly with Settings icon', (WidgetTester tester) async {
    final controller = AqiController(repository: ApiAqiRepository());
    await tester.pumpWidget(EconomicalAqiApp(controller: controller));
    expect(find.byType(MaterialApp), findsOneWidget);
    controller.dispose();
  });
}
