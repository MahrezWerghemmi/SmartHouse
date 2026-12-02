import 'dart:math' as math;
import '../models/house_event.dart';
import '../models/house_overview.dart';

/// Simulated house, used by Demo mode so the app can be shown without the
/// Raspberry Pi (presentations, development, screenshots).
class DemoDataSource {
  final _rng = math.Random();
  double _gas = 180;
  int _spikeTicks = 0;
  bool _motion = false;
  bool _rain = false;
  bool _covered = true;
  final List<HouseEvent> _events = [];

  DemoDataSource() {
    final now = DateTime.now();
    _events.addAll([
      HouseEvent(space: 'Garage', description: 'Motion detected', timestamp: now.subtract(const Duration(minutes: 42)).toIso8601String()),
      HouseEvent(space: 'Roof', description: 'Rain started, cover closed automatically', timestamp: now.subtract(const Duration(hours: 2)).toIso8601String(), severity: 'warning'),
      HouseEvent(space: 'Kitchen', description: 'Gas level back to normal', timestamp: now.subtract(const Duration(hours: 5)).toIso8601String()),
    ]);
  }

  HouseOverview next() {
    // Gas: slow random walk, with an occasional spike that decays.
    if (_spikeTicks > 0) {
      _spikeTicks--;
      _gas += 90 + _rng.nextDouble() * 60;
    } else {
      _gas += (180 - _gas) * 0.12 + (_rng.nextDouble() - 0.5) * 24;
      if (_rng.nextInt(45) == 0) {
        _spikeTicks = 4;
        _log('Kitchen', 'Gas level rising', 'warning');
      }
    }
    _gas = _gas.clamp(60, 1000);

    if (_rng.nextInt(8) == 0) {
      _motion = !_motion;
      if (_motion) _log('Garage', 'Motion detected', 'info');
    }
    if (_rng.nextInt(30) == 0) {
      _rain = !_rain;
      _covered = _rain;
      _log('Roof', _rain ? 'Rain started, cover closed' : 'Rain stopped', _rain ? 'warning' : 'info');
    }

    return HouseOverview(
      garage: GarageStatus(motionDetected: _motion),
      kitchen: KitchenStatus(gasLevel: _gas.roundToDouble()),
      roof: RoofStatus(rainDetected: _rain, covered: _covered),
    );
  }

  List<HouseEvent> events() => List.unmodifiable(_events);

  void _log(String space, String description, String severity) {
    _events.insert(0, HouseEvent(space: space, description: description, timestamp: DateTime.now().toIso8601String(), severity: severity));
    if (_events.length > 40) _events.removeLast();
  }

  /// Canned assistant: answers from the data in the prompt, no network.
  String reply(String message, Map<String, dynamic>? context) {
    final m = message.toLowerCase();
    final gas = context?['kitchen']?['gas_level'];
    final rain = context?['roof']?['rain'] == true;
    final covered = context?['roof']?['covered'] == true;
    final motion = context?['garage']?['motion'] == true;
    if (m.contains('gas')) {
      return 'Kitchen gas sensor (MQ-2) currently reads ${gas ?? 'no value'}. '
          'This is a raw value: it only becomes meaningful once the sensor is calibrated '
          'against known thresholds, so I will not invent a safety limit.';
    }
    if (m.contains('recommend')) {
      return 'Confirmed: garage ${motion ? 'shows motion' : 'is quiet'}, '
          'roof ${rain ? 'has rain' : 'is dry'} and the cover is ${covered ? 'closed' : 'open'}.\n\n'
          'Suggestions: keep the kitchen ventilated if the gas value keeps climbing, '
          'and calibrate the MQ-2 sensor to set a real alert threshold.';
    }
    if (m.contains('event') || m.contains('summar')) {
      return 'Recent activity (demo): ${_events.take(3).map((e) => '${e.space}: ${e.description}').join('; ')}.';
    }
    return 'Demo report. Garage: ${motion ? 'motion detected' : 'no motion'}. '
        'Kitchen gas: ${gas ?? '--'}. Roof: ${rain ? 'raining' : 'dry'}, cover ${covered ? 'closed' : 'open'}. '
        'Turn off Demo mode in Settings to talk to the real assistant.';
  }
}
