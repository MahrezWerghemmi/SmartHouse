import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/house_alert.dart';

class AlertBanner extends StatelessWidget {
  const AlertBanner({super.key, required this.alert, this.onAskAi});
  final HouseAlert alert;
  final VoidCallback? onAskAi;

  @override
  Widget build(BuildContext context) {
    final critical = alert.level == AlertLevel.critical;
    final color = critical ? AppColors.danger : AppColors.warning;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(critical ? Icons.warning_rounded : Icons.error_outline_rounded, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${alert.space} · ${alert.title}', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(alert.message, style: Theme.of(context).textTheme.bodySmall),
            if (onAskAi != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: GestureDetector(
                  onTap: onAskAi,
                  child: Text('Ask the AI what to do →', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5)),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}
