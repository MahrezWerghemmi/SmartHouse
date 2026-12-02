import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../core/config/app_config.dart';
import '../models/house_alert.dart';
import '../models/house_event.dart';
import '../models/house_overview.dart';
import '../repositories/house_repository.dart';
import 'settings_controller.dart';

class HouseController extends ChangeNotifier {
  HouseController(this._repository, this._settings) {
    _settings.addListener(_onSettingsChanged);
    _lastConfig = _configKey;
  }

  final HouseRepository _repository;
  final SettingsController _settings;

  HouseOverview? overview;
  List<HouseEvent> events = [];
  List<HouseAlert> alerts = [];
  final List<double> gasHistory = [];
  DateTime? lastUpdated;
  bool loading = false;
  bool connected = false;
  String? error;
  int vehicleArrivalCount = 0;
  num? lastVehicleArrivalDistance;

  Timer? _timer;
  bool _busy = false;
  bool _disposed = false;
  late String _lastConfig;
  Set<String> _knownAlerts = {};
  bool _vehicleBaselineSet = false;
  bool _previousVehiclePresent = false;

  bool get isDemo => _repository.isDemo;
  double get gasThreshold => _settings.gasThreshold;
  bool get vehiclePresent => overview != null && _isVehiclePresent(overview!);

  String get _configKey =>
      '${_settings.demoMode}|${_settings.normalizedBaseUrl}|${_settings.refreshSeconds}';

  Future<void> refresh() async {
    if (_busy) return;
    _busy = true;
    loading = overview == null;
    error = null;
    _notify();
    try {
      final overviewFuture = _repository.getOverview();
      final eventsFuture =
          _repository.getEvents().catchError((_) => <HouseEvent>[]);
      overview = await overviewFuture;
      events = await eventsFuture;
      connected = true;
      lastUpdated = DateTime.now();
      _track(overview!);
    } catch (e) {
      connected = false;
      error = e.toString();
    } finally {
      _busy = false;
      loading = false;
      _notify();
    }
  }

  void _track(HouseOverview data) {
    final gas = data.kitchen.gasLevel;
    if (gas != null) {
      gasHistory.add(gas.toDouble());
      if (gasHistory.length > AppConfig.historyLength) gasHistory.removeAt(0);
    }
    alerts = HouseAlert.evaluate(data, gasThreshold: _settings.gasThreshold);
    final vehiclePresent = _isVehiclePresent(data);
    if (_vehicleBaselineSet && vehiclePresent && !_previousVehiclePresent) {
      vehicleArrivalCount++;
      lastVehicleArrivalDistance = data.garage.distanceCm;
      if (_settings.haptics) HapticFeedback.heavyImpact();
    }
    _previousVehiclePresent = vehiclePresent;
    _vehicleBaselineSet = true;
    final ids = alerts.map((a) => a.id).toSet();
    // Vibrate once when a new alert appears (not on every refresh).
    if (_settings.haptics && ids.difference(_knownAlerts).isNotEmpty) {
      HapticFeedback.heavyImpact();
    }
    _knownAlerts = ids;
  }

  bool _isVehiclePresent(HouseOverview data) {
    final reported = data.garage.vehiclePresent;
    if (reported != null) return reported;
    final distance = data.garage.distanceCm;
    return distance != null &&
        distance > 0 &&
        distance <= _settings.vehicleDetectionDistanceCm;
  }

  void startAutoRefresh() {
    _timer?.cancel();
    refresh();
    _timer = Timer.periodic(
        Duration(seconds: _settings.refreshSeconds), (_) => refresh());
  }

  void _onSettingsChanged() {
    final key = _configKey;
    if (key != _lastConfig) {
      // Server, demo mode or refresh rate changed: start from a clean slate.
      _lastConfig = key;
      overview = null;
      events = [];
      alerts = [];
      gasHistory.clear();
      _knownAlerts = {};
      _vehicleBaselineSet = false;
      connected = false;
      error = null;
      startAutoRefresh();
    } else {
      // Threshold changes re-evaluate the current reading right away.
      final data = overview;
      if (data != null) {
        alerts =
            HouseAlert.evaluate(data, gasThreshold: _settings.gasThreshold);
        _previousVehiclePresent = _isVehiclePresent(data);
      }
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }
}
