import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/house_overview.dart';
import '../controllers/house_controller.dart';

/// A transparent on-device rule model that finds actionable patterns without
/// sending sensor readings to a cloud AI service.
class SmartInsightCard extends StatelessWidget {
  const SmartInsightCard({super.key, required this.house, required this.data});
  final HouseController house;
  final HouseOverview data;

  @override
  Widget build(BuildContext context) {
    final gas = data.kitchen.gasLevel?.toDouble();
    final history = house.gasHistory;
    final rising = history.length >= 4 &&
        history.takeLast(4).every((v) => v.isFinite) &&
        history[history.length - 1] > history[history.length - 2] &&
        history[history.length - 2] > history[history.length - 3] &&
        history[history.length - 3] > history[history.length - 4];

    late final String title;
    late final String message;
    late final IconData icon;
    late final Color color;
    if (!house.connected) {
      title = 'Live analysis paused';
      message =
          'Reconnect to the Raspberry Pi to analyze current sensor readings.';
      icon = Icons.cloud_off_outlined;
      color = context.mutedText;
    } else if (gas != null && gas >= house.gasThreshold) {
      title = 'Kitchen air needs attention';
      message =
          'The gas sensor is above its configured threshold. Check ventilation and the sensor.';
      icon = Icons.warning_amber_rounded;
      color = AppColors.danger;
    } else if (data.roof.rainDetected && !data.roof.covered) {
      title = 'Rain with roof open';
      message =
          'Rain is detected while the roof cover reports open. Close it if appropriate.';
      icon = Icons.umbrella_outlined;
      color = AppColors.warning;
    } else if (rising) {
      title = 'Gas reading is rising';
      message =
          'The last four readings increased in a row. Keep watching the kitchen sensor.';
      icon = Icons.trending_up_rounded;
      color = AppColors.warning;
    } else if (data.garage.motionDetected) {
      title = 'Garage activity detected';
      message =
          'The motion sensor is active. Check the events list for the latest activity.';
      icon = Icons.directions_run_rounded;
      color = AppColors.info;
    } else {
      title = 'No unusual pattern found';
      message =
          'Current readings are within the configured checks. Analysis updates with live data.';
      icon = Icons.verified_outlined;
      color = AppColors.ok;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('SMART HOUSE INSIGHT',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w800,
                        color: context.mutedText)),
                const SizedBox(height: 4),
                Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(message,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: context.mutedText)),
                const SizedBox(height: 7),
                Text('On-device sensor pattern analysis',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: context.mutedText)),
              ])),
        ]),
      ),
    );
  }
}

extension<T> on List<T> {
  Iterable<T> takeLast(int count) => skip(length > count ? length - count : 0);
}
