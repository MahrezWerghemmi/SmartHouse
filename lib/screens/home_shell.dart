import 'package:flutter/material.dart';
import '../controllers/assistant_controller.dart';
import '../controllers/house_controller.dart';
import '../controllers/settings_controller.dart';
import '../repositories/house_repository.dart';
import 'assistant_screen.dart';
import 'controls_screen.dart';
import 'dashboard_screen.dart';
import 'events_screen.dart';
import 'house_model_screen.dart';
import 'settings_screen.dart';

/// Root navigation: bottom bar on phones, side rail on tablets / desktop.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.house,
    required this.assistant,
    required this.settings,
    required this.repository,
  });
  final HouseController house;
  final AssistantController assistant;
  final SettingsController settings;
  final HouseRepository repository;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final GlobalKey<ControlsScreenState> _controlsKey =
      GlobalKey<ControlsScreenState>();
  late int _lastVehicleArrivalCount;

  static const _titles = [
    'Smart House AI',
    'Events',
    'House Model',
    'Controls',
    'AI Assistant',
    'Settings'
  ];
  static const _destinations = [
    (Icons.dashboard_outlined, Icons.dashboard, 'Home'),
    (Icons.history_outlined, Icons.history, 'Events'),
    (Icons.view_in_ar_outlined, Icons.view_in_ar, 'Model'),
    (Icons.tune_outlined, Icons.tune, 'Controls'),
    (Icons.auto_awesome_outlined, Icons.auto_awesome, 'Assistant'),
    (Icons.settings_outlined, Icons.settings, 'Settings'),
  ];

  HouseController get house => widget.house;
  AssistantController get ai => widget.assistant;

  @override
  void initState() {
    super.initState();
    _lastVehicleArrivalCount = house.vehicleArrivalCount;
    house.addListener(_onHouseUpdate);
  }

  @override
  void dispose() {
    house.removeListener(_onHouseUpdate);
    super.dispose();
  }

  void _onHouseUpdate() {
    if (!mounted || house.vehicleArrivalCount <= _lastVehicleArrivalCount) {
      return;
    }
    _lastVehicleArrivalCount = house.vehicleArrivalCount;
    final distance = house.lastVehicleArrivalDistance;
    setState(() => _index = 3);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controlsKey.currentState
          ?.requestGarageCodeForArrival(distance: distance);
    });
  }

  void _go(int i) => setState(() => _index = i);

  void _askOverview() {
    _go(4);
    ai.houseOverview(house.overview);
  }

  List<Widget> _actions() => switch (_index) {
        0 => [
            IconButton(
                tooltip: 'Refresh',
                onPressed: house.refresh,
                icon: const Icon(Icons.refresh))
          ],
        1 => [
            IconButton(
              tooltip: 'Summarize with AI',
              onPressed: () {
                _go(4);
                ai.summarizeEvents(house.events, house.overview);
              },
              icon: const Icon(Icons.auto_awesome),
            ),
          ],
        2 => [
            IconButton(
                tooltip: 'Refresh',
                onPressed: house.refresh,
                icon: const Icon(Icons.refresh))
          ],
        3 => [
            IconButton(
                tooltip: 'Refresh',
                onPressed: house.refresh,
                icon: const Icon(Icons.refresh))
          ],
        4 => [
            IconButton(
              tooltip: 'Clear conversation',
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Clear conversation?'),
                    content: const Text(
                        'This removes the saved chat history from this device.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Clear')),
                    ],
                  ),
                );
                if (ok == true) ai.clear();
              },
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        _ => const [],
      };

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final body = IndexedStack(index: _index, children: [
      DashboardScreen(
        house: house,
        onAskAi: (_) => _askOverview(),
        onOpenEvents: () => _go(1),
        onOpenSettings: () => _go(5),
        onEnableDemo: () => widget.settings.setDemoMode(true),
      ),
      EventsScreen(house: house),
      HouseModelScreen(house: house),
      ControlsScreen(
          key: _controlsKey, house: house, repository: widget.repository),
      AssistantScreen(controller: ai, houseController: house),
      SettingsScreen(settings: widget.settings, repository: widget.repository),
    ]);

    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index]), actions: _actions()),
      body: wide
          ? Row(children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: _go,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final d in _destinations)
                    NavigationRailDestination(
                        icon: Icon(d.$1),
                        selectedIcon: Icon(d.$2),
                        label: Text(d.$3)),
                ],
              ),
              Expanded(child: body),
            ])
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _go,
              destinations: [
                for (final d in _destinations)
                  NavigationDestination(
                      icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
              ],
            ),
    );
  }
}
