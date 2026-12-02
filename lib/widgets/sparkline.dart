import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Minimal live line chart with a dashed threshold line.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, required this.color, this.threshold, this.height = 90});
  final List<double> values;
  final Color color;
  final double? threshold;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _SparkPainter(List.of(values), color, threshold, Theme.of(context).dividerColor)),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.threshold, this.grid);
  final List<double> values;
  final Color color;
  final double? threshold;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final hi = math.max(values.reduce(math.max), threshold ?? 0) * 1.1;
    final lo = 0.0;
    final span = (hi - lo) == 0 ? 1.0 : hi - lo;
    double y(double v) => size.height - ((v - lo) / span) * (size.height - 8) - 4;
    final dx = size.width / (values.length - 1);

    final path = Path()..moveTo(0, y(values.first));
    for (var i = 1; i < values.length; i++) {
      final prev = Offset((i - 1) * dx, y(values[i - 1]));
      final cur = Offset(i * dx, y(values[i]));
      final mid = (prev.dx + cur.dx) / 2;
      path.cubicTo(mid, prev.dy, mid, cur.dy, cur.dx, cur.dy);
    }

    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.32), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );

    if (threshold != null) {
      final ty = y(threshold!);
      final dash = Paint()
        ..color = grid
        ..strokeWidth = 1.4;
      for (double x = 0; x < size.width; x += 10) {
        canvas.drawLine(Offset(x, ty), Offset(math.min(x + 5, size.width), ty), dash);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(size.width, y(values.last)), 4.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.color != color || old.threshold != threshold || old.values.length != values.length ||
      (values.isNotEmpty && old.values.isNotEmpty && old.values.last != values.last);
}
