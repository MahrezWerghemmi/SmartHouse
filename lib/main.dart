import 'package:flutter/material.dart';
import 'app.dart';
import 'controllers/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsController.load();
  runApp(SmartHouseApp(settings: settings));
}
