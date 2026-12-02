
import 'package:flutter/material.dart';
import '../controllers/house_controller.dart';
import '../core/theme/app_theme.dart';
import '../repositories/house_repository.dart';

class ControlsScreen extends StatefulWidget {
  const ControlsScreen({
    super.key,
    required this.house,
    required this.repository,
  });

  final HouseController house;
  final HouseRepository repository;

  @override
  State<ControlsScreen> createState() => ControlsScreenState();
}

class ControlsScreenState extends State<ControlsScreen> {
  bool _busy = false;
  bool _arrivalPromptOpen = false;
  late int _lastArrivalCount;

  bool get _canControl =>
      widget.house.connected && !widget.house.isDemo && !_busy;

  @override
  void initState() {
    super.initState();
    _lastArrivalCount = widget.house.vehicleArrivalCount;
    widget.house.addListener(_onHouseChanged);
  }

  @override
  void didUpdateWidget(covariant ControlsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.house != widget.house) {
      oldWidget.house.removeListener(_onHouseChanged);
      _lastArrivalCount = widget.house.vehicleArrivalCount;
      widget.house.addListener(_onHouseChanged);
    }
  }

  @override
  void dispose() {
    widget.house.removeListener(_onHouseChanged);
    super.dispose();
  }

  // Show the garage password dialog when a NEW vehicle is detected.
  void _onHouseChanged() {
    final count = widget.house.vehicleArrivalCount;

    if (count > _lastArrivalCount) {
      _lastArrivalCount = count;

      final distance = widget.house.lastVehicleArrivalDistance;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          requestGarageCodeForArrival(distance: distance);
        }
      });
    }
  }

  Future<void> _silenceBuzzer() async {
    await _run(() => widget.repository.silenceBuzzer());
  }

  Future<void> _setRoofCover(bool covered) async {
    await _run(() => widget.repository.setRoofCover(covered));
  }

  Future<void> requestGarageCodeForArrival({num? distance}) async {
    if (!mounted || _arrivalPromptOpen) return;

    _arrivalPromptOpen = true;

    try {
      await _openGarage(
        arrivalDistance: distance,
        vehicleArrived: true,
      );
    } finally {
      _arrivalPromptOpen = false;
    }
  }

  Future<void> _openGarage({
    num? arrivalDistance,
    bool vehicleArrived = false,
  }) async {
    final codeController = TextEditingController();

    final code = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.directions_car, color: Colors.orange),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                vehicleArrived ? 'Vehicle detected!' : 'Open garage',
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (vehicleArrived) ...[
              Text(
                arrivalDistance == null
                    ? 'A vehicle has been detected near your garage.'
                    : 'A vehicle is ${arrivalDistance.toStringAsFixed(0)} cm from your garage.',
              ),
              const SizedBox(height: 12),
              const Text('Enter your access code to open the garage.'),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: codeController,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              onSubmitted: (value) {
                Navigator.pop(dialogContext, value.trim());
              },
              decoration: const InputDecoration(
                labelText: 'Access code',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(
                dialogContext,
                codeController.text.trim(),
              );
            },
            child: const Text('Verify code'),
          ),
        ],
      ),
    );

    codeController.dispose();

    if (code == null || code.isEmpty) return;

    await _run(() => widget.repository.openGarageWithCode(code));
  }

  Future<void> _run(Future<String> Function() action) async {
    if (!_canControl) return;

    setState(() => _busy = true);

    String message;

    try {
      message = await action();
      await widget.house.refresh();
    } catch (error) {
      message = error.toString();
    }

    if (!mounted) return;

    setState(() => _busy = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.house,
    builder: (context, _) {
      final data = widget.house.overview;
      final allowed = _canControl;

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(
                widget.house.connected
                    ? Icons.wifi
                    : Icons.wifi_off,
                color: widget.house.connected
                    ? AppColors.ok
                    : AppColors.warning,
              ),
              title: Text(
                widget.house.isDemo
                    ? 'Demo mode'
                    : widget.house.connected
                    ? 'Raspberry Pi connected'
                    : 'Raspberry Pi offline',
              ),
              subtitle: Text(
                widget.house.isDemo
                    ? 'Turn off Demo mode to control real devices.'
                    : 'The Raspberry Pi automatically manages the fans and sensors.',
              ),
            ),
          ),

          const SizedBox(height: 12),

          // KITCHEN
          _section(
            context,
            'Kitchen',
            Icons.kitchen_outlined,
            [
              ListTile(
                leading: const Icon(Icons.air),
                title: const Text('Kitchen fan'),
                subtitle: const Text('Automatically controlled by gas sensor'),
                trailing: _stateText(data?.kitchen.fanActive),
              ),

              const Divider(height: 1),

              ListTile(
                leading: const Icon(Icons.sensors_outlined),
                title: const Text('Gas sensor'),
                trailing: Text(
                  data?.kitchen.gasLevel == null
                      ? 'No data'
                      : '${data!.kitchen.gasLevel!.toStringAsFixed(0)} raw',
                ),
              ),

              const Divider(height: 1),

              ListTile(
                leading: Icon(
                  Icons.notifications_active_outlined,
                  color: data?.kitchen.buzzerActive == true
                      ? Colors.red
                      : null,
                ),
                title: const Text('Gas alarm buzzer'),
                subtitle: Text(
                  data?.kitchen.buzzerActive == null
                      ? 'No status reported'
                      : data!.kitchen.buzzerActive!
                      ? 'Alarm is active'
                      : 'Alarm is silent',
                ),
                trailing: data?.kitchen.buzzerActive == true
                    ? FilledButton.tonal(
                  onPressed:
                  allowed ? _silenceBuzzer : null,
                  child: const Text('Silence'),
                )
                    : const Icon(
                  Icons.check_circle_outline,
                  color: AppColors.ok,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // LIVING ROOM
          _section(
            context,
            'Living room',
            Icons.weekend_outlined,
            [
              ListTile(
                leading: const Icon(Icons.air),
                title: const Text('Living room fan'),
                subtitle: const Text(
                  'Automatically controlled by temperature sensor',
                ),
                trailing: _stateText(data?.livingRoom.fanActive),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // ROOF
          _section(
            context,
            'Roof control',
            Icons.roofing_outlined,
            [
              ListTile(
                leading: const Icon(Icons.water_drop_outlined),
                title: const Text('Rain sensor'),
                trailing: Text(
                  data == null
                      ? 'No data'
                      : data.roof.rainDetected
                      ? 'Rain detected'
                      : 'Dry',
                ),
              ),

              ListTile(
                leading: const Icon(Icons.roofing_outlined),
                title: const Text('Cover servo'),
                subtitle: Text(
                  data == null
                      ? 'No status data'
                      : data.roof.covered
                      ? 'Cover is closed'
                      : 'Cover is open',
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: allowed
                            ? () => _setRoofCover(false)
                            : null,
                        child: const Text('Open cover'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: allowed
                            ? () => _setRoofCover(true)
                            : null,
                        child: const Text('Close cover'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // GARAGE
          _section(
            context,
            'Garage',
            Icons.garage_outlined,
            [
              ListTile(
                leading: const Icon(Icons.directions_run_outlined),
                title: const Text('Motion detector'),
                trailing: Text(
                  data == null
                      ? 'No data'
                      : data.garage.motionDetected
                      ? 'Motion'
                      : 'Clear',
                ),
              ),

              ListTile(
                leading: const Icon(Icons.straighten_outlined),
                title: const Text('Ultrasonic sensor'),
                trailing: Text(
                  data?.garage.distanceCm == null
                      ? 'No reading'
                      : '${data!.garage.distanceCm!.toStringAsFixed(0)} cm',
                ),
              ),

              ListTile(
                leading: const Icon(Icons.door_front_door_outlined),
                title: const Text('Garage servo'),
                trailing: Text(
                  data?.garage.doorOpen == null
                      ? 'No status'
                      : data!.garage.doorOpen!
                      ? 'Open'
                      : 'Closed',
                ),
              ),

              const Divider(height: 1),

              const Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.lock_outline),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'The garage waits for vehicle detection and requires the access code before opening.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            'Control requests are verified and executed by the Raspberry Pi.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.mutedText),
            textAlign: TextAlign.center,
          ),
        ],
      );
    },
  );

  Widget _stateText(bool? value) {
    if (value == null) {
      return const Text('Unknown');
    }

    return Text(
      value ? 'ON' : 'OFF',
      style: TextStyle(
        fontWeight: FontWeight.bold,
        color: value ? AppColors.ok : context.mutedText,
      ),
    );
  }

  Widget _section(
      BuildContext context,
      String title,
      IconData icon,
      List<Widget> children,
      ) =>
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            ListTile(
              leading: Icon(
                icon,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const Divider(height: 1),
            ...children,
          ],
        ),
      );
}