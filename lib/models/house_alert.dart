import 'house_overview.dart';

enum AlertLevel { warning, critical }

/// A problem derived from the current sensor readings.
class HouseAlert {
  const HouseAlert({required this.id, required this.level, required this.title, required this.message, required this.space});
  final String id;
  final AlertLevel level;
  final String title;
  final String message;
  final String space;

  static List<HouseAlert> evaluate(HouseOverview data, {required double gasThreshold}) {
    final alerts = <HouseAlert>[];
    final gas = data.kitchen.gasLevel;
    if (gas != null && gas >= gasThreshold) {
      final severe = gas >= gasThreshold * 1.5;
      alerts.add(HouseAlert(
        id: 'gas',
        level: severe ? AlertLevel.critical : AlertLevel.warning,
        space: 'Kitchen',
        title: severe ? 'High gas level' : 'Gas level rising',
        message: 'Reading ${gas.toStringAsFixed(0)} is above your threshold (${gasThreshold.toStringAsFixed(0)}). '
            'Ventilate and check the stove.',
      ));
    }
    if (data.roof.rainDetected && !data.roof.covered) {
      alerts.add(const HouseAlert(
        id: 'rain_open',
        level: AlertLevel.warning,
        space: 'Roof',
        title: 'Rain with roof cover open',
        message: 'Rain is detected but the cover is open.',
      ));
    }
    return alerts;
  }
}
