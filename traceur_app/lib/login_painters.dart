import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:traceur_app/welcome_painters.dart';

class LoginBackgroundPainter extends CustomPainter {
  const LoginBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final bounds = Offset.zero & size;

    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF2F8BE6), Color(0xFF8FD0F5), Color(0xFFDFF3FB)],
          stops: [0, 0.45, 0.78],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(bounds),
    );

    _drawOverhangingBranch(canvas, size);
    drawStylizedTree(
      canvas,
      Offset(width * 0.98, height * 0.82),
      height * 0.76,
      const Color(0xFF76502F),
      const Color(0xFF286D35),
    );

    drawPastureHills(
      canvas,
      Rect.fromLTWH(0, height * 0.46, width, height * 0.54),
      distantColor: const Color(0xFFB7DF9A),
      nearColor: const Color(0xFF82C65A),
    );

    final meadow = Path()
      ..moveTo(0, height * 0.78)
      ..quadraticBezierTo(
        width * 0.38,
        height * 0.68,
        width * 0.68,
        height * 0.79,
      )
      ..quadraticBezierTo(
        width * 0.86,
        height * 0.86,
        width,
        height * 0.74,
      )
      ..lineTo(width, height)
      ..lineTo(0, height)
      ..close();
    canvas.drawPath(
      meadow,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF7CC94B), Color(0xFF3E9B34)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(bounds),
    );

    _drawFarm(canvas, size);
    drawStylizedTree(
      canvas,
      Offset(width * 0.67, height * 0.83),
      height * 0.23,
      const Color(0xFF76502F),
      const Color(0xFF347F36),
    );
    drawWoodenFence(
      canvas,
      Rect.fromLTWH(
        width * 0.015,
        height * 0.83,
        width * 0.97,
        height * 0.14,
      ),
      color: const Color(0xFF80502F),
    );
    drawStylizedCow(
      canvas,
      Rect.fromLTWH(
        width * 0.035,
        height * 0.755,
        width * 0.28,
        height * 0.17,
      ),
      grazing: true,
    );
    _drawFlowers(canvas, size);
  }

  void _drawOverhangingBranch(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final branchPaint = Paint()
      ..color = const Color(0xFF76502F)
      ..strokeWidth = math.max(3.0, width * 0.012)
      ..strokeCap = StrokeCap.round;
    final branch = Path()
      ..moveTo(-width * 0.03, height * 0.12)
      ..quadraticBezierTo(
        width * 0.22,
        height * 0.04,
        width * 0.52,
        height * 0.2,
      );
    canvas.drawPath(
      branch,
      branchPaint
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );

    for (final leaf in [
      Offset(width * 0.1, height * 0.08),
      Offset(width * 0.2, height * 0.13),
      Offset(width * 0.3, height * 0.09),
      Offset(width * 0.4, height * 0.17),
      Offset(width * 0.15, height * 0.21),
      Offset(width * 0.36, height * 0.04),
    ]) {
      final leafPaint = Paint()
        ..color = leaf.dy < height * 0.1
            ? const Color(0xFF2F7A37)
            : const Color(0xFF428C3B);
      canvas.save();
      canvas.translate(leaf.dx, leaf.dy);
      canvas.rotate(-0.45);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: width * 0.085,
          height: height * 0.035,
        ),
        leafPaint,
      );
      canvas.restore();
    }
  }

  void _drawFarm(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final barn = Rect.fromLTWH(
      width * 0.73,
      height * 0.65,
      width * 0.19,
      height * 0.18,
    );
    final wall = Paint()..color = const Color(0xFFC62828);
    canvas.drawRRect(
      RRect.fromRectAndRadius(barn, const Radius.circular(3)),
      wall,
    );

    final roof = Path()
      ..moveTo(barn.left - width * 0.025, barn.top + 2)
      ..lineTo(barn.left + barn.width * 0.5, barn.top - height * 0.075)
      ..lineTo(barn.right + width * 0.025, barn.top + 2)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF657781));

    final door = Rect.fromLTWH(
      barn.left + barn.width * 0.34,
      barn.top + barn.height * 0.4,
      barn.width * 0.32,
      barn.height * 0.6,
    );
    canvas.drawRect(door, Paint()..color = const Color(0xFFFFFDF7));
    final doorCross = Paint()
      ..color = const Color(0xFF8A9695)
      ..strokeWidth = 1.6;
    canvas
      ..drawLine(door.topLeft, door.bottomRight, doorCross)
      ..drawLine(door.topRight, door.bottomLeft, doorCross);

    final windowPaint = Paint()..color = const Color(0xFFFFE6A7);
    canvas
      ..drawRect(
        Rect.fromLTWH(
          barn.left + barn.width * 0.1,
          barn.top + barn.height * 0.28,
          barn.width * 0.15,
          barn.height * 0.15,
        ),
        windowPaint,
      )
      ..drawRect(
        Rect.fromLTWH(
          barn.left + barn.width * 0.75,
          barn.top + barn.height * 0.28,
          barn.width * 0.15,
          barn.height * 0.15,
        ),
        windowPaint,
      );

    final silo = Rect.fromLTWH(
      width * 0.925,
      height * 0.64,
      width * 0.055,
      height * 0.19,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(silo, const Radius.circular(8)),
      Paint()..color = const Color(0xFF9BAEB8),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(silo.center.dx, silo.top + 1),
        width: silo.width,
        height: height * 0.025,
      ),
      Paint()..color = const Color(0xFF718995),
    );
    canvas.drawLine(
      Offset(silo.left + silo.width * 0.28, silo.top + height * 0.03),
      Offset(silo.left + silo.width * 0.28, silo.bottom - height * 0.02),
      Paint()
        ..color = const Color(0xFFC9D6DB)
        ..strokeWidth = 1,
    );
  }

  void _drawFlowers(Canvas canvas, Size size) {
    final locations = [
      Offset(size.width * 0.1, size.height * 0.95),
      Offset(size.width * 0.24, size.height * 0.91),
      Offset(size.width * 0.42, size.height * 0.97),
      Offset(size.width * 0.59, size.height * 0.93),
      Offset(size.width * 0.84, size.height * 0.96),
    ];
    for (var index = 0; index < locations.length; index++) {
      final center = locations[index];
      final color = index.isEven ? Colors.white : const Color(0xFFFFE477);
      canvas.drawLine(
        center.translate(0, 2),
        center.translate(0, size.height * 0.018),
        Paint()
          ..color = const Color(0xFF397E34)
          ..strokeWidth = 1,
      );
      canvas.drawCircle(center, size.width * 0.009, Paint()..color = color);
      canvas.drawCircle(
        center.translate(-size.width * 0.01, 0),
        size.width * 0.006,
        Paint()..color = color,
      );
      canvas.drawCircle(
        center.translate(size.width * 0.01, 0),
        size.width * 0.006,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant LoginBackgroundPainter oldDelegate) => false;
}

class LoginCloudsPainter extends CustomPainter {
  const LoginCloudsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawCloud(
      canvas,
      Offset(size.width * 0.78, size.height * 0.12),
      size.width * 0.32,
    );
    _drawCloud(
      canvas,
      Offset(size.width * 0.12, size.height * 0.34),
      size.width * 0.36,
    );
    _drawCloud(
      canvas,
      Offset(size.width * 0.53, size.height * 0.2),
      size.width * 0.17,
    );
  }

  void _drawCloud(Canvas canvas, Offset center, double width) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.84)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    final height = width * 0.38;
    canvas
      ..drawCircle(
        Offset(center.dx - width * 0.22, center.dy + height * 0.05),
        height * 0.42,
        paint,
      )
      ..drawCircle(
        Offset(center.dx, center.dy - height * 0.1),
        height * 0.58,
        paint,
      )
      ..drawCircle(
        Offset(center.dx + width * 0.24, center.dy + height * 0.08),
        height * 0.42,
        paint,
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + width * 0.02, center.dy + height * 0.25),
          width: width * 0.8,
          height: height * 0.55,
        ),
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant LoginCloudsPainter oldDelegate) => false;
}

class LoginBadgeLandscapePainter extends CustomPainter {
  const LoginBadgeLandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFE5F5FE), Color(0xFFD4EEDE)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(bounds),
    );
    drawPastureHills(
      canvas,
      Rect.fromLTWH(0, size.height * 0.36, size.width, size.height * 0.64),
      distantColor: const Color(0xFFA5D987),
      nearColor: const Color(0xFF4BAE49),
    );

    final furrows = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (var index = 0; index < 3; index++) {
      final y = size.height * (0.78 + index * 0.07);
      final line = Path()
        ..moveTo(size.width * 0.08, y)
        ..quadraticBezierTo(
          size.width * 0.5,
          y - size.height * 0.08,
          size.width * 0.92,
          y,
        );
      canvas.drawPath(line, furrows);
    }
  }

  @override
  bool shouldRepaint(covariant LoginBadgeLandscapePainter oldDelegate) => false;
}
