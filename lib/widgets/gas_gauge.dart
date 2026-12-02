import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Animated semicircular gauge for the kitchen gas reading.
class GasGauge extends StatelessWidget {
  const GasGauge({super.key, required this.value, required this.threshold});
  final double? value;
  final double threshold;

  @override
  Widget build(BuildContext context) {
    final v = value;
    final max = math.max(threshold * 2, (v ?? 0) * 1.25);
    final ratio = v == null ? 0.0 : (v / max).clamp(0.0, 1.0);
    final color = v == null
        ? context.mutedText
        : v >= threshold * 1.5
            ? AppColors.danger
            : v >= threshold
                ? AppColors.warning
                : AppColors.ok;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: ratio),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => SizedBox(
        height: 120,
        child: CustomPaint(
          painter: _GaugePainter(
            ratio: animated,
            thresholdRatio: (threshold / max).clamp(0.0, 1.0),
            color: color,
            track: context.outlineColor,
            tick: context.mutedText,
          ),
          child: Align(
            alignment: const Alignment(0, 0.55),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                v == null ? '--' : v.toStringAsFixed(0),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: color),
              ),
              Text('raw MQ-2 value', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.mutedText)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.ratio, required this.thresholdRatio, required this.color, required this.track, required this.tick});
  final double ratio;
  final double thresholdRatio;
  final Color color;
  final Color track;
  final Color tick;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final radius = math.min(size.width / 2, size.height) - stroke;
    final center = Offset(size.width / 2, size.height - 6);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, base..color = track);
    if (ratio > 0) {
      canvas.drawArc(rect, math.pi, math.pi * ratio, false, base..color = color);
    }
    // Threshold marker.
    final angle = math.pi + math.pi * thresholdRatio;
    final inner = center + Offset(math.cos(angle), math.sin(angle)) * (radius - stroke);
    final outer = center + Offset(math.cos(angle), math.sin(angle)) * (radius + stroke);
    canvas.drawLine(inner, outer, Paint()..color = tick..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.ratio != ratio || old.color != color || old.thresholdRatio != thresholdRatio || old.track != track;
}
