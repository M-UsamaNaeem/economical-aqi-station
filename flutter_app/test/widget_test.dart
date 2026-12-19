import 'package:flutter_test/flutter_test.dart';

import 'package:economical_aqi_app/data/api_aqi_repository.dart';
import 'package:economical_aqi_app/main.dart';
import 'package:economical_aqi_app/state/aqi_controller.dart';

void main() {
  testWidgets('EcoAQI app builds cleanly', (WidgetTester tester) async {
    final controller = AqiController(repository: ApiAqiRepository());
    await tester.pumpWidget(EconomicalAqiApp(controller: controller));
    expect(find.text('User AQI'), findsOneWidget);
    expect(find.text('Admin Panel'), findsOneWidget);
    controller.dispose();
  });
}
