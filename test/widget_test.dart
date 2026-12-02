import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_house/app.dart';
import 'package:smart_house/controllers/settings_controller.dart';
import 'package:smart_house/models/house_alert.dart';
import 'package:smart_house/models/house_overview.dart';

void main() {
  testWidgets('App starts in demo mode and shows live data', (tester) async {
    SharedPreferences.setMockInitialValues({'demo_mode': true});
    final settings = await SettingsController.load();
    await tester.pumpWidget(SmartHouseApp(settings: settings));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Smart House AI'), findsWidgets);
    expect(find.text('Demo mode'), findsWidgets);
    // Stop the periodic refresh timer before the test ends.
    await tester.pumpWidget(const SizedBox());
  });

  test('Gas above threshold raises an alert', () {
    const data = HouseOverview(
      garage: GarageStatus(motionDetected: false),
      kitchen: KitchenStatus(gasLevel: 700),
      roof: RoofStatus(rainDetected: true, covered: false),
    );
    final alerts = HouseAlert.evaluate(data, gasThreshold: 600);
    expect(alerts.map((a) => a.id), containsAll(['gas', 'rain_open']));
  });

  test('Normal readings raise no alert', () {
    const data = HouseOverview(
      garage: GarageStatus(motionDetected: true),
      kitchen: KitchenStatus(gasLevel: 120),
      roof: RoofStatus(rainDetected: false, covered: true),
    );
    expect(HouseAlert.evaluate(data, gasThreshold: 600), isEmpty);
  });
}
