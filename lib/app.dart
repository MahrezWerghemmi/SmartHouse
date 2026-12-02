import 'package:flutter/material.dart';
import 'controllers/assistant_controller.dart';
import 'controllers/house_controller.dart';
import 'controllers/settings_controller.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'repositories/house_repository.dart';
import 'screens/home_shell.dart';
import 'services/demo_data_source.dart';

class SmartHouseApp extends StatefulWidget {
  const SmartHouseApp({super.key, required this.settings});
  final SettingsController settings;

  @override
  State<SmartHouseApp> createState() => _SmartHouseAppState();
}

class _SmartHouseAppState extends State<SmartHouseApp> {
  late final ApiClient _api;
  late final HouseRepository _repository;
  late final HouseController _house;
  late final AssistantController _assistant;

  @override
  void initState() {
    super.initState();
    final settings = widget.settings;
    // The client reads the address on every call, so changing it in Settings
    // takes effect immediately.
    _api = ApiClient(baseUrl: () => settings.normalizedBaseUrl);
    _repository = HouseRepository(_api, settings, DemoDataSource());
    _house = HouseController(_repository, settings)..startAutoRefresh();
    _assistant = AssistantController(_repository, settings);
  }

  @override
  void dispose() {
    _house.dispose();
    _assistant.dispose();
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) => MaterialApp(
          title: 'Smart House AI',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: widget.settings.themeMode,
          home: HomeShell(
            house: _house,
            assistant: _assistant,
            settings: widget.settings,
            repository: _repository,
          ),
        ),
      );
}
