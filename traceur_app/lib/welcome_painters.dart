import 'dart:math' as math;

import 'package:flutter/material.dart';

class WelcomeHeaderWaveClipper extends CustomClipper<Path> {
  const WelcomeHeaderWaveClipper();

  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height - 28)
      ..cubicTo(
        size.width * 0.24,
        size.height + 5,
        size.width * 0.48,
        size.height - 45,
        size.width * 0.72,
        size.height - 24,
      )
      ..quadraticBezierTo(
        size.width * 0.87,
        size.height - 7,
        size.width,
        size.height - 27,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant WelcomeHeaderWaveClipper oldClipper) => false;
}

class SatellitePainter extends CustomPainter {
  const SatellitePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 80, size.height / 58);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-math.pi / 6);
    canvas.scale(scale);

    final panelPaint = Paint()..color = const Color(0xFF46A9EC);
    final panelBorder = Paint()
      ..color = const Color(0xFFDAF2FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final gridPaint = Paint()
      ..color = const Color(0xFFB8E5FF)
      ..strokeWidth = 0.8;

    _drawSolarPanel(
      canvas,
      const Rect.fromLTWH(-38, -11, 23, 22),
      panelPaint,
      panelBorder,
      gridPaint,
    );
    _drawSolarPanel(
      canvas,
      const Rect.fromLTWH(15, -11, 23, 22),
      panelPaint,
      panelBorder,
      gridPaint,
    );

    final body = Paint()..color = const Color(0xFFE7EEF0);
    final bodyOutline = Paint()
      ..color = const Color(0xFF77868B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-12, -9, 24, 18),
          const Radius.circular(4),
        ),
        body,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-12, -9, 24, 18),
          const Radius.circular(4),
        ),
        bodyOutline,
      )
      ..drawCircle(
        Offset.zero,
        4.2,
        Paint()..color = const Color(0xFFBAC8CC),
      );

    final antenna = Paint()
      ..color = const Color(0xFFE8F1F2)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(0, -9), const Offset(7, -21), antenna)
      ..drawCircle(
        const Offset(7, -21),
        2.3,
        Paint()..color = const Color(0xFFE8F1F2),
      )
      ..drawLine(const Offset(-15, 0), const Offset(-19, 0), antenna)
      ..drawLine(const Offset(15, 0), const Offset(19, 0), antenna);
    canvas.restore();
  }

  void _drawSolarPanel(
    Canvas canvas,
    Rect rect,
    Paint fill,
    Paint border,
    Paint grid,
  ) {
    canvas
      ..drawRect(rect, fill)
      ..drawRect(rect, border);
    for (var i = 1; i < 3; i++) {
      final x = rect.left + rect.width * i / 3;
      final y = rect.top + rect.height * i / 3;
      canvas
        ..drawLine(Offset(x, rect.top), Offset(x, rect.bottom), grid)
        ..drawLine(Offset(rect.left, y), Offset(rect.right, y), grid);
    }
  }

  @override
  bool shouldRepaint(covariant SatellitePainter oldDelegate) => false;
}

class HeroPasturePainter extends CustomPainter {
  const HeroPasturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final bounds = Offset.zero & size;

    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFCDE9FA), Color(0xFFEAF7FF)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(bounds),
    );

    drawSoftCloud(canvas, Offset(width * 0.58, height * 0.17), width * 0.17);
    drawSoftCloud(canvas, Offset(width * 0.84, height * 0.28), width * 0.2);
    canvas.drawCircle(
      Offset(width * 0.9, height * 0.12),
      math.min(width, height) * 0.055,
      Paint()..color = const Color(0xFFFFF4C7),
    );

    final distantHill = Path()
      ..moveTo(0, height * 0.69)
      ..quadraticBezierTo(
        width * 0.24,
        height * 0.5,
        width * 0.49,
        height * 0.69,
      )
      ..quadraticBezierTo(
        width * 0.74,
        height * 0.48,
        width,
        height * 0.64,
      )
      ..lineTo(width, height)
      ..lineTo(0, height)
      ..close();
    canvas.drawPath(distantHill, Paint()..color = const Color(0xFF9CD37C));

    final pasture = Path()
      ..moveTo(0, height * 0.8)
      ..quadraticBezierTo(
        width * 0.4,
        height * 0.63,
        width * 0.67,
        height * 0.78,
      )
      ..quadraticBezierTo(
        width * 0.87,
        height * 0.91,
        width,
        height * 0.73,
      )
      ..lineTo(width, height)
      ..lineTo(0, height)
      ..close();
    canvas.drawPath(
      pasture,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF7BC84B), Color(0xFF3FA63E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(bounds),
    );

    drawStylizedTree(
      canvas,
      Offset(width * 0.2, height * 0.62),
      height * 0.42,
      const Color(0xFF80502F),
      const Color(0xFF398A3D),
    );
    drawStylizedCow(
      canvas,
      Rect.fromLTWH(
        width * 0.53,
        height * 0.56,
        width * 0.4,
        height * 0.38,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant HeroPasturePainter oldDelegate) => false;
}

class LocationRingsPainter extends CustomPainter {
  const LocationRingsPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.47;
    final pulse = 1 + progress * 0.06;
    for (var ring = 0; ring < 3; ring++) {
      final ringRadius = radius * (0.53 + ring * 0.22) * pulse;
      final opacity = 0.23 - ring * 0.055;
      canvas.drawCircle(
        center,
        ringRadius,
        Paint()
          ..color = Colors.white.withValues(alpha: opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    canvas.drawCircle(
      center,
      radius * 0.38,
      Paint()..color = Colors.white.withValues(alpha: 0.07),
    );
  }

  @override
  bool shouldRepaint(covariant LocationRingsPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class LiveMapMiniPainter extends CustomPainter {
  const LiveMapMiniPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFE9F7D9), Color(0xFFBCE4A0), Color(0xFF98D27C)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(bounds),
    );

    final road = Path()
      ..moveTo(-4, size.height * 0.72)
      ..cubicTo(
        size.width * 0.2,
        size.height * 0.42,
        size.width * 0.46,
        size.height * 0.94,
        size.width * 0.7,
        size.height * 0.55,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.25,
        size.width + 4,
        size.height * 0.45,
      );
    canvas.drawPath(
      road,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    final route = Path()
      ..moveTo(size.width * 0.25, size.height * 0.28)
      ..cubicTo(
        size.width * 0.38,
        size.height * 0.05,
        size.width * 0.52,
        size.height * 0.8,
        size.width * 0.73,
        size.height * 0.3,
      );
    _drawDottedPath(
      canvas,
      route,
      Paint()
        ..color = const Color(0xFF238B3D)
        ..strokeWidth = 2,
    );

    drawStylizedTree(
      canvas,
      Offset(size.width * 0.1, size.height * 0.49),
      size.height * 0.42,
      const Color(0xFF80502F),
      const Color(0xFF4F9B47),
    );
    drawStylizedTree(
      canvas,
      Offset(size.width * 0.89, size.height * 0.58),
      size.height * 0.33,
      const Color(0xFF80502F),
      const Color(0xFF438D3F),
    );
    _drawPinMarker(
      canvas,
      Offset(size.width * 0.51, size.height * 0.39),
      7,
      const Color(0xFF16843A),
    );
  }

  @override
  bool shouldRepaint(covariant LiveMapMiniPainter oldDelegate) => false;
}

class SecurityPenMiniPainter extends CustomPainter {
  const SecurityPenMiniPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFDDF2CF), Color(0xFF9FD47B)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(bounds),
    );

    final fence = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3;
    final pen = Rect.fromCenter(
      center: Offset(size.width * 0.48, size.height * 0.55),
      width: size.width * 0.47,
      height: size.height * 0.78,
    );
    canvas
      ..drawOval(pen, fence)
      ..drawOval(
        Rect.fromCenter(
          center: pen.center,
          width: pen.width * 0.83,
          height: pen.height * 0.74,
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    for (var i = 0; i < 8; i++) {
      final angle = math.pi * 2 * i / 8;
      final point = Offset(
        pen.center.dx + math.cos(angle) * pen.width * 0.5,
        pen.center.dy + math.sin(angle) * pen.height * 0.5,
      );
      canvas.drawCircle(point, 2.3, Paint()..color = Colors.white);
    }

    drawStylizedCow(
      canvas,
      Rect.fromCenter(
        center: Offset(size.width * 0.48, size.height * 0.56),
        width: size.width * 0.3,
        height: size.height * 0.5,
      ),
    );

    final badgeCenter = Offset(size.width * 0.89, size.height * 0.79);
    canvas.drawCircle(
      badgeCenter,
      13,
      Paint()..color = const Color(0xFF1B9E3E),
    );
    final check = Path()
      ..moveTo(badgeCenter.dx - 5, badgeCenter.dy)
      ..lineTo(badgeCenter.dx - 1.5, badgeCenter.dy + 3.5)
      ..lineTo(badgeCenter.dx + 5.5, badgeCenter.dy - 4.5);
    canvas.drawPath(
      check,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant SecurityPenMiniPainter oldDelegate) => false;
}

class RouteMiniPainter extends CustomPainter {
  const RouteMiniPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final route = Path()
      ..moveTo(size.width * 0.05, size.height * 0.78)
      ..cubicTo(
        size.width * 0.26,
        size.height * 0.1,
        size.width * 0.52,
        size.height * 1.05,
        size.width * 0.94,
        size.height * 0.24,
      );
    _drawDottedPath(
      canvas,
      route,
      Paint()
        ..color = const Color(0xFF2EAA4A)
        ..strokeWidth = 2.3,
    );
    _drawPinMarker(
      canvas,
      Offset(size.width * 0.08, size.height * 0.55),
      6.5,
      const Color(0xFF1B9E3E),
    );
    _drawPinMarker(
      canvas,
      Offset(size.width * 0.92, size.height * 0.3),
      7,
      const Color(0xFF1B9E3E),
    );
  }

  @override
  bool shouldRepaint(covariant RouteMiniPainter oldDelegate) => false;
}

class BottomLandscapePainter extends CustomPainter {
  const BottomLandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    drawPastureHills(canvas, Offset.zero & size);
    drawStylizedTree(
      canvas,
      Offset(size.width * 0.1, size.height * 0.68),
      size.height * 0.48,
      const Color(0xFF80502F),
      const Color(0xFF328B3C),
    );
    drawStylizedTree(
      canvas,
      Offset(size.width * 0.92, size.height * 0.68),
      size.height * 0.42,
      const Color(0xFF80502F),
      const Color(0xFF328B3C),
    );
    drawWoodenFence(
      canvas,
      Rect.fromLTWH(
        size.width * 0.7,
        size.height * 0.63,
        size.width * 0.24,
        size.height * 0.27,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant BottomLandscapePainter oldDelegate) => false;
}

void drawPastureHills(
  Canvas canvas,
  Rect bounds, {
  Color distantColor = const Color(0xFFB7E3A0),
  Color nearColor = const Color(0xFF65BA55),
}) {
  final width = bounds.width;
  final height = bounds.height;
  final x = bounds.left;
  final y = bounds.top;

  final distantHill = Path()
    ..moveTo(x, y + height * 0.36)
    ..quadraticBezierTo(
      x + width * 0.3,
      y + height * 0.02,
      x + width * 0.58,
      y + height * 0.38,
    )
    ..quadraticBezierTo(
      x + width * 0.84,
      y + height * 0.63,
      x + width,
      y + height * 0.29,
    )
    ..lineTo(x + width, y + height)
    ..lineTo(x, y + height)
    ..close();
  canvas.drawPath(
    distantHill,
    Paint()..color = distantColor.withValues(alpha: 0.76),
  );

  final nearHill = Path()
    ..moveTo(x, y + height * 0.66)
    ..quadraticBezierTo(
      x + width * 0.35,
      y + height * 0.35,
      x + width * 0.64,
      y + height * 0.66,
    )
    ..quadraticBezierTo(
      x + width * 0.85,
      y + height * 0.84,
      x + width,
      y + height * 0.5,
    )
    ..lineTo(x + width, y + height)
    ..lineTo(x, y + height)
    ..close();
  canvas.drawPath(nearHill, Paint()..color = nearColor);
}

void drawWoodenFence(
  Canvas canvas,
  Rect bounds, {
  Color color = const Color(0xFF80502F),
}) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = math.max(2.0, bounds.height * 0.08)
    ..strokeCap = StrokeCap.round;
  final firstRailY = bounds.top + bounds.height * 0.25;
  final secondRailY = bounds.top + bounds.height * 0.61;
  canvas
    ..drawLine(
      Offset(bounds.left, firstRailY),
      Offset(bounds.right, firstRailY),
      paint,
    )
    ..drawLine(
      Offset(bounds.left, secondRailY),
      Offset(bounds.right, secondRailY),
      paint,
    );
  for (var index = 0; index < 5; index++) {
    final x = bounds.left + bounds.width * index / 4;
    canvas.drawLine(
      Offset(x, firstRailY - bounds.height * 0.2),
      Offset(x, bounds.bottom),
      paint,
    );
  }
}

void drawSoftCloud(Canvas canvas, Offset center, double width) {
  final paint = Paint()..color = Colors.white.withValues(alpha: 0.88);
  final height = width * 0.42;
  canvas
    ..drawCircle(
      Offset(center.dx - width * 0.22, center.dy + height * 0.1),
      height * 0.42,
      paint,
    )
    ..drawCircle(
      Offset(center.dx, center.dy - height * 0.12),
      height * 0.58,
      paint,
    )
    ..drawCircle(
      Offset(center.dx + width * 0.25, center.dy + height * 0.08),
      height * 0.43,
      paint,
    )
    ..drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + width * 0.02, center.dy + height * 0.28),
        width: width * 0.8,
        height: height * 0.56,
      ),
      paint,
    );
}

void drawStylizedTree(
  Canvas canvas,
  Offset base,
  double height,
  Color trunkColor,
  Color leafColor,
) {
  final trunkWidth = height * 0.16;
  final trunkHeight = height * 0.48;
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(
        base.dx - trunkWidth / 2,
        base.dy - trunkHeight,
        trunkWidth,
        trunkHeight,
      ),
      Radius.circular(trunkWidth * 0.2),
    ),
    Paint()..color = trunkColor,
  );
  final leaves = Paint()..color = leafColor;
  canvas
    ..drawCircle(Offset(base.dx, base.dy - height * 0.76), height * 0.27, leaves)
    ..drawCircle(
      Offset(base.dx - height * 0.2, base.dy - height * 0.61),
      height * 0.23,
      leaves,
    )
    ..drawCircle(
      Offset(base.dx + height * 0.2, base.dy - height * 0.61),
      height * 0.23,
      leaves,
    );
}

void drawStylizedCow(
  Canvas canvas,
  Rect bounds, {
  bool grazing = false,
}) {
  final white = Paint()..color = const Color(0xFFFFFEFA);
  final black = Paint()..color = const Color(0xFF202923);
  final muzzle = Paint()..color = const Color(0xFFE9A997);
  final body = Rect.fromLTWH(
    bounds.left + bounds.width * 0.08,
    bounds.top + bounds.height * 0.32,
    bounds.width * 0.62,
    bounds.height * 0.42,
  );
  canvas.drawOval(body, white);
  canvas.drawOval(
    Rect.fromLTWH(
      body.left + body.width * 0.18,
      body.top + body.height * 0.08,
      body.width * 0.22,
      body.height * 0.43,
    ),
    black,
  );
  canvas.drawOval(
    Rect.fromLTWH(
      body.left + body.width * 0.57,
      body.top + body.height * 0.39,
      body.width * 0.25,
      body.height * 0.38,
    ),
    black,
  );
  canvas.drawOval(
    Rect.fromLTWH(
      body.left + body.width * 0.42,
      body.bottom - body.height * 0.1,
      body.width * 0.2,
      body.height * 0.2,
    ),
    Paint()..color = const Color(0xFFF0B7B0),
  );

  final legWidth = math.max(2.2, bounds.width * 0.055);
  final legTop = body.bottom - 1;
  final legBottom = bounds.bottom;
  for (final fraction in [0.2, 0.42, 0.68, 0.86]) {
    final x = body.left + body.width * fraction;
    canvas.drawLine(
      Offset(x, legTop),
      Offset(x, legBottom),
      Paint()
        ..color = const Color(0xFF343E37)
        ..strokeWidth = legWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  final head = Rect.fromLTWH(
    bounds.left + bounds.width * 0.62,
    bounds.top + bounds.height * (grazing ? 0.34 : 0.18),
    bounds.width * 0.28,
    bounds.height * 0.39,
  );
  canvas.drawOval(head, white);
  canvas.drawOval(
    Rect.fromLTWH(
      head.left + head.width * 0.08,
      head.top + head.height * 0.57,
      head.width * 0.86,
      head.height * 0.35,
    ),
    muzzle,
  );
  canvas.drawCircle(
    Offset(head.left + head.width * 0.7, head.top + head.height * 0.38),
    math.max(1.2, bounds.width * 0.015),
    black,
  );
  canvas.drawLine(
    Offset(body.left, body.top + body.height * 0.22),
    Offset(bounds.left, bounds.top + bounds.height * 0.03),
    Paint()
      ..color = const Color(0xFF343E37)
      ..strokeWidth = math.max(1.5, bounds.width * 0.025)
      ..strokeCap = StrokeCap.round,
  );
}

void _drawDottedPath(Canvas canvas, Path path, Paint paint) {
  final dottedPaint = Paint()
    ..color = paint.color
    ..strokeWidth = paint.strokeWidth
    ..strokeCap = StrokeCap.round;
  for (final metric in path.computeMetrics()) {
    for (var distance = 0.0; distance < metric.length; distance += 7) {
      final end = math.min(distance + 2.2, metric.length);
      canvas.drawPath(metric.extractPath(distance, end), dottedPaint);
    }
  }
}

void _drawPinMarker(Canvas canvas, Offset point, double radius, Color color) {
  final tip = Path()
    ..moveTo(point.dx - radius * 0.58, point.dy + radius * 0.38)
    ..lineTo(point.dx, point.dy + radius * 1.65)
    ..lineTo(point.dx + radius * 0.58, point.dy + radius * 0.38)
    ..close();
  canvas.drawPath(tip, Paint()..color = color);
  canvas.drawCircle(point, radius, Paint()..color = color);
  canvas.drawCircle(
    point,
    radius * 0.34,
    Paint()..color = Colors.white,
  );
}
