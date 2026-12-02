import 'package:flutter/material.dart';
import '../controllers/settings_controller.dart';
import '../core/theme/app_theme.dart';
import '../repositories/house_repository.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen(
      {super.key, required this.settings, required this.repository});
  final SettingsController settings;
  final HouseRepository repository;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _url =
      TextEditingController(text: widget.settings.baseUrl);
  final _formKey = GlobalKey<FormState>();
  bool _testing = false;
  SettingsController get s => widget.settings;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await s.setBaseUrl(_url.text);
    setState(() => _testing = true);
    String message;
    try {
      await widget.repository.testConnection();
      message = s.demoMode
          ? 'Raspberry Pi reachable ✓ Dashboard is still using Demo mode.'
          : 'Connected to the Raspberry Pi ✓';
    } catch (e) {
      message = e.toString();
    }
    if (!mounted) return;
    setState(() => _testing = false);
    _toast(message);
  }

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: s,
        builder: (context, _) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  _group('Connection', [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Form(
                        key: _formKey,
                        child: TextFormField(
                          controller: _url,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _saveAndTest(),
                          validator: (v) =>
                              SettingsController.isValidUrl(v ?? '')
                                  ? null
                                  : 'Enter an address like 192.168.1.100:8000',
                          decoration: const InputDecoration(
                            labelText: 'Raspberry Pi address',
                            hintText: '192.168.1.100',
                            helperText:
                                'Port 8000 is added automatically when you enter only the IP.',
                            prefixIcon: Icon(Icons.router_outlined),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.tonalIcon(
                          onPressed: _testing ? null : _saveAndTest,
                          icon: _testing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.wifi_tethering),
                          label: Text(_testing ? 'Testing…' : 'Save & test'),
                        ),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary: const Icon(Icons.play_circle_outline),
                      title: const Text('Demo mode'),
                      subtitle: const Text(
                          'Simulated sensors and AI, no Raspberry Pi needed'),
                      value: s.demoMode,
                      onChanged: s.setDemoMode,
                    ),
                  ]),
                  _group('Monitoring', [
                    ListTile(
                      leading: const Icon(Icons.timer_outlined),
                      title: const Text('Refresh every'),
                      trailing: Text('${s.refreshSeconds} s',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Slider(
                      min: 2,
                      max: 30,
                      divisions: 14,
                      value: s.refreshSeconds.clamp(2, 30).toDouble(),
                      label: '${s.refreshSeconds} s',
                      onChanged: (v) => s.setRefreshSeconds(v.round()),
                    ),
                    ListTile(
                      leading: const Icon(Icons.gas_meter_outlined),
                      title: const Text('Gas alert threshold'),
                      subtitle: const Text(
                          'Raw MQ-2 value. Calibrate your sensor before relying on it.'),
                      trailing: Text(s.gasThreshold.toStringAsFixed(0),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Slider(
                      min: 100,
                      max: 1000,
                      divisions: 90,
                      value: s.gasThreshold.clamp(100, 1000).toDouble(),
                      label: s.gasThreshold.toStringAsFixed(0),
                      onChanged: (v) => s.setGasThreshold(v),
                    ),
                    ListTile(
                      leading: const Icon(Icons.directions_car_outlined),
                      title: const Text('Garage vehicle distance'),
                      subtitle: const Text(
                          'Alert when the ultrasonic sensor detects an object within this distance.'),
                      trailing: Text(
                          '${s.vehicleDetectionDistanceCm.toStringAsFixed(0)} cm',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Slider(
                      min: 20,
                      max: 200,
                      divisions: 18,
                      value: s.vehicleDetectionDistanceCm.clamp(20, 200),
                      label:
                          '${s.vehicleDetectionDistanceCm.toStringAsFixed(0)} cm',
                      onChanged: s.setVehicleDetectionDistance,
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.vibration),
                      title: const Text('Vibrate on new alert'),
                      value: s.haptics,
                      onChanged: s.setHaptics,
                    ),
                  ]),
                  _group('Appearance', [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                                value: ThemeMode.system,
                                icon: Icon(Icons.brightness_auto),
                                label: Text('Auto')),
                            ButtonSegment(
                                value: ThemeMode.light,
                                icon: Icon(Icons.light_mode_outlined),
                                label: Text('Light')),
                            ButtonSegment(
                                value: ThemeMode.dark,
                                icon: Icon(Icons.dark_mode_outlined),
                                label: Text('Dark')),
                          ],
                          selected: {s.themeMode},
                          onSelectionChanged: (v) => s.setThemeMode(v.first),
                        ),
                      ),
                    ),
                  ]),
                  _group('About', const [
                    ListTile(
                      leading: Icon(Icons.info_outline),
                      title: Text('Smart House AI'),
                      subtitle: Text(
                          'Version 1.1.0 · Garage, Kitchen and Roof monitoring with an AI assistant'),
                    ),
                  ]),
                ]),
          ),
        ),
      );

  Widget _group(String title, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Text(title.toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: context.mutedText,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w800)),
          ),
          Card(clipBehavior: Clip.antiAlias, child: Column(children: children)),
        ]),
      );
}
