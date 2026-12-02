import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// A small cutaway apartment rendered from 3D coordinates. The room geometry,
/// furniture, walls and sensor labels all use the same yaw/pitch projection.
class HouseScenePainter extends CustomPainter {
  const HouseScenePainter({
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.connected,
    required this.garageMotion,
    required this.garageVehiclePresent,
    required this.garageDoorOpen,
    required this.garageDistance,
    required this.gas,
    required this.gasThreshold,
    required this.buzzer,
    required this.fan,
    required this.livingMotion,
    required this.livingFan,
    required this.rain,
    required this.covered,
    required this.roofServo,
  });

  final double yaw;
  final double pitch;
  final double zoom;
  final bool connected;
  final bool garageMotion;
  final bool garageVehiclePresent;
  final bool? garageDoorOpen;
  final num? garageDistance;
  final num? gas;
  final double gasThreshold;
  final bool? buzzer;
  final bool? fan;
  final bool? livingMotion;
  final bool? livingFan;
  final bool rain;
  final bool covered;
  final bool? roofServo;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF46C83D), Color(0xFF138A37)],
      ).createShader(bounds);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, const Radius.circular(18)),
      background,
    );
    _drawHud(canvas, connected);

    final scale = math.min(size.width / 7.4, size.height / 7.4) * zoom;
    final center = Offset(size.width / 2, size.height * .55);
    final elevation = (.58 + pitch).clamp(.2, .92).toDouble();
    final cosYaw = math.cos(yaw);
    final sinYaw = math.sin(yaw);

    double depth(_P3 p) {
      final x = p.x - 2;
      final y = p.y - 2;
      final rx = x * cosYaw - y * sinYaw;
      final ry = x * sinYaw + y * cosYaw;
      return rx + ry;
    }

    Offset project(_P3 p) {
      final x = p.x - 2;
      final y = p.y - 2;
      final rx = x * cosYaw - y * sinYaw;
      final ry = x * sinYaw + y * cosYaw;
      final tilt = math.sin(elevation);
      final vertical = (rx + ry) * tilt - p.z * math.cos(elevation);
      return Offset(
        center.dx + (rx - ry) * .866 * scale,
        center.dy + vertical * scale,
      );
    }

    const floor = [
      Color(0xFF9B6845), // kitchen
      Color(0xFFB17A50), // garage
      Color(0xFFAA7651), // living room
      Color(0xFFBD8A5C), // roof terrace
    ];
    final footprint = _polygon(
      [_P3(0, 0, 0), _P3(4, 0, 0), _P3(4, 4, 0), _P3(0, 4, 0)],
      project,
    );
    canvas.drawPath(
      footprint.shift(const Offset(0, 5)),
      Paint()..color = Colors.black.withValues(alpha: .18),
    );
    for (var i = 0; i < floor.length; i++) {
      final x = i % 2 == 0 ? 0.0 : 2.0;
      final y = i < 2 ? 0.0 : 2.0;
      final room = Path()
        ..moveTo(project(_P3(x, y, 0)).dx, project(_P3(x, y, 0)).dy)
        ..lineTo(project(_P3(x + 2, y, 0)).dx, project(_P3(x + 2, y, 0)).dy)
        ..lineTo(
            project(_P3(x + 2, y + 2, 0)).dx, project(_P3(x + 2, y + 2, 0)).dy)
        ..lineTo(project(_P3(x, y + 2, 0)).dx, project(_P3(x, y + 2, 0)).dy)
        ..close();
      canvas.drawPath(room, Paint()..color = floor[i]);
      canvas.drawPath(
        room,
        Paint()
          ..color = Colors.white.withValues(alpha: .18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    // Fine floorboard lines make the cutaway read like an apartment render.
    final plank = Paint()
      ..color = const Color(0xFF5E3E2D).withValues(alpha: .22)
      ..strokeWidth = 1;
    for (var y = .18; y < 4; y += .24) {
      _line(canvas, _P3(0, y, .012), _P3(4, y, .012), project, plank);
    }

    final faces = <_Face>[];
    void box(double x, double y, double z, double w, double d, double h,
        Color top, Color sideX, Color sideY) {
      _addBoxFaces(
        faces,
        x,
        y,
        z,
        w,
        d,
        h,
        top,
        sideX,
        sideY,
        cosYaw + sinYaw > 0,
        cosYaw - sinYaw > 0,
        depth,
      );
    }

    final white = const Color(0xFFF5F5EF);
    final wallSide = const Color(0xFFDADDD8);
    // Open toward the viewer: only the two far exterior walls are full height.
    if (cosYaw + sinYaw > 0) {
      box(0, 0, 0, .11, 4, 1.2, white, wallSide, white);
    } else {
      box(3.89, 0, 0, .11, 4, 1.2, white, wallSide, white);
    }
    if (cosYaw - sinYaw > 0) {
      box(0, 0, 0, 4, .11, 1.2, white, wallSide, white);
    } else {
      box(0, 3.89, 0, 4, .11, 1.2, white, wallSide, white);
    }

    // Room dividers with door openings.
    box(1.95, 0, 0, .1, 1.15, .95, white, wallSide, white);
    box(1.95, 2.8, 0, .1, 1.2, .95, white, wallSide, white);
    box(0, 1.95, 0, 1.2, .1, .95, white, wallSide, white);
    box(2.8, 1.95, 0, 1.2, .1, .95, white, wallSide, white);

    // Kitchen: counters, an island, cooktop and a small dining table.
    box(.2, .16, 0, 1.55, .34, .62, const Color(0xFFE4E0D6),
        const Color(0xFF9EAAAB), const Color(0xFFB8C0BC));
    box(.42, .78, 0, 1.12, .56, .56, const Color(0xFFECE8DE),
        const Color(0xFFB5B8B1), const Color(0xFFD4D2C8));
    box(.52, .88, .56, .36, .28, .035, const Color(0xFF31383A),
        const Color(0xFF31383A), const Color(0xFF31383A));
    box(.3, 1.53, 0, .7, .42, .38, const Color(0xFFECE5D8),
        const Color(0xFF9B795D), const Color(0xFFB48D6A));

    // Garage: low blue car body, cabin and wheel markers.
    if (garageVehiclePresent) {
      box(2.35, .58, .12, 1.32, .86, .34, const Color(0xFF3984C5),
          const Color(0xFF236298), const Color(0xFF2E75B0));
      box(2.64, .72, .46, .72, .55, .34, const Color(0xFFB9E4F6),
          const Color(0xFF3D7291), const Color(0xFF5A95B1));
      _dot(canvas, project(_P3(2.55, .62, .15)), 4.5, const Color(0xFF20282D));
      _dot(canvas, project(_P3(3.53, .62, .15)), 4.5, const Color(0xFF20282D));
    }

    // Living room: sofa, cushions, coffee table and media console.
    box(.25, 2.4, 0, 1.25, .48, .32, const Color(0xFF596B83),
        const Color(0xFF3F526A), const Color(0xFF4D6078));
    box(.25, 2.82, 0, 1.25, .16, .56, const Color(0xFF667B93),
        const Color(0xFF465A72), const Color(0xFF526780));
    box(.58, 3.36, 0, .92, .42, .3, const Color(0xFFDFD5C7),
        const Color(0xFF9D8470), const Color(0xFFB3977F));
    box(.18, 3.7, 0, 1.1, .2, .42, const Color(0xFF403F43),
        const Color(0xFF2E3034), const Color(0xFF38393D));

    // Roof zone: servo-controlled retractable cover and rain sensor post.
    box(
        2.2,
        2.18,
        1.03,
        covered ? 1.58 : .72,
        1.45,
        .08,
        covered ? const Color(0xFF788C9B) : const Color(0xFF91A3AD),
        const Color(0xFF596D79),
        const Color(0xFF687C88));
    box(2.1, 2.16, 0, .08, .08, 1.12, const Color(0xFF53616B),
        const Color(0xFF48555F), const Color(0xFF53616B));
    box(3.76, 2.16, 0, .08, .08, 1.12, const Color(0xFF53616B),
        const Color(0xFF48555F), const Color(0xFF53616B));
    box(2.1, 3.57, 0, .08, .08, 1.12, const Color(0xFF53616B),
        const Color(0xFF48555F), const Color(0xFF53616B));
    box(3.76, 3.57, 0, .08, .08, 1.12, const Color(0xFF53616B),
        const Color(0xFF48555F), const Color(0xFF53616B));

    faces.sort((a, b) => a.depth.compareTo(b.depth));
    for (final face in faces) {
      final path = _polygon(face.points, project);
      canvas.drawPath(path, Paint()..color = face.color);
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.black.withValues(alpha: .12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .7,
      );
    }

    // Live sensor markers and room labels float just above each room.
    final gasColor = gas == null
        ? Colors.white70
        : gas! >= gasThreshold
            ? AppColors.danger
            : AppColors.ok;
    _roomTag(
        canvas,
        project(_P3(1, 1, 1.12)),
        'KITCHEN',
        'Gas ${gas?.toStringAsFixed(0) ?? '--'}  F${_toggle(fan)} B${_toggle(buzzer)}',
        gasColor);
    _roomTag(
        canvas,
        project(_P3(3, 1, 1.05)),
        'GARAGE',
        '${garageVehiclePresent ? 'Car' : 'Clear'} · ${garageDistance?.toStringAsFixed(0) ?? '--'}cm · Door ${garageDoorOpen == true ? 'open' : garageDoorOpen == false ? 'closed' : '?'}',
        garageVehiclePresent ? AppColors.info : AppColors.ok);
    _roomTag(
        canvas,
        project(_P3(1, 3, 1.05)),
        'LIVING ROOM',
        '${livingMotion == null ? 'No motion data' : livingMotion! ? 'Motion' : 'Clear'} · Fan ${_toggle(livingFan)}',
        livingMotion == true || livingFan == true
            ? AppColors.info
            : Colors.white70);
    _roomTag(
        canvas,
        project(_P3(3, 3, 1.48)),
        'ROOF CONTROL',
        '${rain ? 'Rain' : 'Dry'} · cover ${covered ? 'closed' : 'open'} · servo ${_toggle(roofServo)}',
        rain ? AppColors.warning : AppColors.ok);

    // Small glowing sensor points echo the connected-device markers in the reference.
    _dot(canvas, project(_P3(.3, .28, .75)), 5, gasColor);
    _dot(canvas, project(_P3(2.15, .3, .82)), 5,
        garageMotion ? AppColors.info : AppColors.ok);
    _dot(canvas, project(_P3(3.8, .4, .6)), 5, AppColors.info);
    _dot(canvas, project(_P3(3.9, 3.5, 1.56)), 5,
        rain ? AppColors.warning : AppColors.info);
    _fan(canvas, project(_P3(.42, 3.62, .72)),
        livingFan == true ? AppColors.info : Colors.white70);
  }

  String _toggle(bool? value) => value == null
      ? '?'
      : value
          ? '+'
          : '-';

  void _addBoxFaces(
    List<_Face> faces,
    double x,
    double y,
    double z,
    double w,
    double d,
    double h,
    Color top,
    Color sideX,
    Color sideY,
    bool showPositiveX,
    bool showPositiveY,
    double Function(_P3) depth,
  ) {
    final p000 = _P3(x, y, z);
    final p100 = _P3(x + w, y, z);
    final p110 = _P3(x + w, y + d, z);
    final p010 = _P3(x, y + d, z);
    final p001 = _P3(x, y, z + h);
    final p101 = _P3(x + w, y, z + h);
    final p111 = _P3(x + w, y + d, z + h);
    final p011 = _P3(x, y + d, z + h);
    void add(List<_P3> points, Color color) {
      faces.add(_Face(points, color,
          points.map(depth).reduce((a, b) => a + b) / points.length));
    }

    add([p001, p101, p111, p011], top);
    if (showPositiveX) {
      add([p100, p110, p111, p101], sideX);
    } else {
      add([p000, p010, p011, p001], sideX);
    }
    if (showPositiveY) {
      add([p010, p110, p111, p011], sideY);
    } else {
      add([p000, p100, p101, p001], sideY);
    }
  }

  Path _polygon(List<_P3> points, Offset Function(_P3) project) {
    final first = project(points.first);
    final path = Path()..moveTo(first.dx, first.dy);
    for (final point in points.skip(1)) {
      final projected = project(point);
      path.lineTo(projected.dx, projected.dy);
    }
    return path..close();
  }

  void _line(
      Canvas canvas, _P3 a, _P3 b, Offset Function(_P3) project, Paint paint) {
    canvas.drawLine(project(a), project(b), paint);
  }

  void _dot(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawCircle(
        center, radius + 4, Paint()..color = color.withValues(alpha: .2));
    canvas.drawCircle(center, radius, Paint()..color = color);
  }

  void _drawHud(Canvas canvas, bool live) {
    final label =
        live ? 'LIVE · DRAG TO ROTATE 360°' : 'OFFLINE · LAST SENSOR VALUES';
    final color = live ? AppColors.ok : AppColors.warning;
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: .5),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 260);
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(12, 12, painter.width + 24, 30),
      const Radius.circular(15),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xD91A2920));
    canvas.drawCircle(
        Offset(rect.left + 10, rect.center.dy), 3, Paint()..color = color);
    painter.paint(canvas, Offset(rect.left + 18, rect.top + 9));
  }

  void _fan(Canvas canvas, Offset center, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, 3, Paint()..color = color);
    for (var i = 0; i < 3; i++) {
      final angle = yaw + i * math.pi * 2 / 3;
      final end = center + Offset(math.cos(angle), math.sin(angle)) * 11;
      canvas.drawLine(center, end, paint);
      canvas.drawCircle(end, 2.5, Paint()..color = color);
    }
    canvas.drawCircle(
      center,
      15,
      Paint()
        ..color = color.withValues(alpha: .3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  void _roomTag(
      Canvas canvas, Offset anchor, String title, String value, Color color) {
    final titlePainter = TextPainter(
      text: TextSpan(
          text: title,
          style: const TextStyle(
              color: Colors.white70,
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: .7)),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 112);
    final valuePainter = TextPainter(
      text: TextSpan(
          text: value,
          style: TextStyle(
              color: Colors.white, fontSize: 8, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 112);
    final width =
        math.max(titlePainter.width, valuePainter.width).toDouble() + 17;
    final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: anchor, width: width, height: 31),
        const Radius.circular(7));
    canvas.drawRRect(rect, Paint()..color = const Color(0xE8212B26));
    canvas.drawRRect(
        rect,
        Paint()
          ..color = color.withValues(alpha: .8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    _dot(canvas, Offset(rect.left + 7, rect.center.dy), 2.4, color);
    titlePainter.paint(canvas, Offset(rect.left + 13, rect.top + 4));
    valuePainter.paint(canvas, Offset(rect.left + 13, rect.top + 16));
  }

  @override
  bool shouldRepaint(HouseScenePainter old) =>
      yaw != old.yaw ||
      pitch != old.pitch ||
      zoom != old.zoom ||
      garageMotion != old.garageMotion ||
      garageVehiclePresent != old.garageVehiclePresent ||
      garageDoorOpen != old.garageDoorOpen ||
      garageDistance != old.garageDistance ||
      gas != old.gas ||
      gasThreshold != old.gasThreshold ||
      buzzer != old.buzzer ||
      fan != old.fan ||
      livingMotion != old.livingMotion ||
      livingFan != old.livingFan ||
      rain != old.rain ||
      covered != old.covered ||
      roofServo != old.roofServo ||
      connected != old.connected;
}

class _Face {
  const _Face(this.points, this.color, this.depth);
  final List<_P3> points;
  final Color color;
  final double depth;
}

class _P3 {
  const _P3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;
}
