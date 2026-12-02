import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/app_config.dart';

/// User settings, persisted on the device.
class SettingsController extends ChangeNotifier {
  SettingsController._(this._prefs) {
    baseUrl = _prefs.getString(_kUrl) ?? AppConfig.defaultBaseUrl;
    demoMode = _prefs.getBool(_kDemo) ?? false;
    refreshSeconds =
        _prefs.getInt(_kRefresh) ?? AppConfig.defaultRefreshSeconds;
    gasThreshold = _prefs.getDouble(_kGas) ?? AppConfig.defaultGasThreshold;
    vehicleDetectionDistanceCm = _prefs.getDouble(_kVehicleDistance) ??
        AppConfig.defaultVehicleDistanceCm;
    haptics = _prefs.getBool(_kHaptics) ?? true;
    final mode = _prefs.getString(_kTheme);
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == mode,
      orElse: () => ThemeMode.system,
    );
  }

  static const _kUrl = 'base_url';
  static const _kDemo = 'demo_mode';
  static const _kRefresh = 'refresh_seconds';
  static const _kGas = 'gas_threshold';
  static const _kVehicleDistance = 'vehicle_detection_distance_cm';
  static const _kHaptics = 'haptics';
  static const _kTheme = 'theme_mode';

  final SharedPreferences _prefs;

  late String baseUrl;
  late bool demoMode;
  late int refreshSeconds;
  late double gasThreshold;
  late double vehicleDetectionDistanceCm;
  late bool haptics;
  late ThemeMode themeMode;

  static Future<SettingsController> load() async =>
      SettingsController._(await SharedPreferences.getInstance());

  /// Normalised server URL: trimmed, with a scheme and no trailing slash.
  String get normalizedBaseUrl {
    var url = baseUrl.trim();
    if (url.isEmpty) return url;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    final uri = Uri.parse(url);
    // The Pi API runs on port 8000 by default. When users enter only the Pi's
    // IP address, Uri otherwise assumes port 80 and the connection fails.
    final normalized =
        uri.hasPort ? uri : uri.replace(port: AppConfig.defaultApiPort);
    return normalized.toString().replaceFirst(RegExp(r'/+$'), '');
  }

  static bool isValidUrl(String value) {
    var v = value.trim();
    if (v.isEmpty) return false;
    if (!v.startsWith('http://') && !v.startsWith('https://')) v = 'http://$v';
    final uri = Uri.tryParse(v);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        (!uri.hasPort || (uri.port > 0 && uri.port <= 65535));
  }

  Future<void> setBaseUrl(String value) async {
    baseUrl = value.trim();
    await _prefs.setString(_kUrl, baseUrl);
    notifyListeners();
  }

  Future<void> setDemoMode(bool value) async {
    demoMode = value;
    await _prefs.setBool(_kDemo, value);
    notifyListeners();
  }

  Future<void> setRefreshSeconds(int value) async {
    refreshSeconds = value;
    await _prefs.setInt(_kRefresh, value);
    notifyListeners();
  }

  Future<void> setGasThreshold(double value) async {
    gasThreshold = value;
    await _prefs.setDouble(_kGas, value);
    notifyListeners();
  }

  Future<void> setVehicleDetectionDistance(double value) async {
    vehicleDetectionDistanceCm = value;
    await _prefs.setDouble(_kVehicleDistance, value);
    notifyListeners();
  }

  Future<void> setHaptics(bool value) async {
    haptics = value;
    await _prefs.setBool(_kHaptics, value);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode value) async {
    themeMode = value;
    await _prefs.setString(_kTheme, value.name);
    notifyListeners();
  }

  SharedPreferences get prefs => _prefs;
}
