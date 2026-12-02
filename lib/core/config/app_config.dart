
/// Default values. Everything here can be changed at runtime in the
/// Settings screen (and is then persisted on the device).
class AppConfig {
  AppConfig._();

  // Default Raspberry Pi address, reachable from the phone.
  static const String defaultBaseUrl =
      'http://192.168.100.53:8000';

  static const int defaultApiPort = 8000;

  static const Duration connectTimeout = Duration(seconds: 6);
  static const Duration receiveTimeout = Duration(seconds: 30);

  static const int defaultRefreshSeconds = 5;

  // Raw MQ-2 sensor value above which gas is flagged.
  static const double defaultGasThreshold = 600;

  // Vehicle detection distance in centimeters.
  static const double defaultVehicleDistanceCm = 80;

  // Number of readings kept in memory for the live chart.
  static const int historyLength = 40;
  static const int maxStoredMessages = 60;
}
