import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/game_data.dart';

/// เอฟเฟกต์ภัยพิบัติซ้อนทับฉาก t = 0..1 (ความคืบหน้าของการจำลอง)
class DisasterEffectPainter extends CustomPainter {
  final DisasterType type;
  final double t;
  DisasterEffectPainter(this.type, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    switch (type) {
      case DisasterType.storm:
        _storm(canvas, size);
      case DisasterType.flood:
        _flood(canvas, size);
      case DisasterType.earthquake:
        _quake(canvas, size);
      case DisasterType.wildfire:
        _fire(canvas, size);
    }
  }

  void _storm(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size,
        Paint()..color = const Color(0xFF0B1626).withValues(alpha: 0.35));
    final rnd = Random(7);
    final rain = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 1.4;
    for (var i = 0; i < 110; i++) {
      final x0 = rnd.nextDouble() * size.width;
      final speed = 0.8 + rnd.nextDouble() * 1.4;
      final y0 = ((rnd.nextDouble() + t * 6 * speed) % 1.0) * size.height;
      canvas.drawLine(Offset(x0, y0), Offset(x0 - 10, y0 + 24), rain);
    }
    // ฟ้าผ่า
    final phase = (t * 10) % 2.0;
    if (phase < 0.12) {
      canvas.drawRect(Offset.zero & size,
          Paint()..color = Colors.white.withValues(alpha: 0.35));
    }
  }

  void _flood(Canvas canvas, Size size) {
    final level = size.height * (1 - 0.1 - 0.4 * Curves.easeIn.transform(t));
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += 8) {
      final y = level + sin(x / 28 + t * 28) * 7;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF4FC3F7).withValues(alpha: 0.55),
              const Color(0xFF0D3B66).withValues(alpha: 0.8),
            ],
          ).createShader(Offset.zero & size));
    // ฝน
    final rnd = Random(3);
    final rain = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 1.2;
    for (var i = 0; i < 50; i++) {
      final x0 = rnd.nextDouble() * size.width;
      final y0 = ((rnd.nextDouble() + t * 4) % 1.0) * size.height * 0.7;
      canvas.drawLine(Offset(x0, y0), Offset(x0 - 6, y0 + 16), rain);
    }
  }

  void _quake(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size,
        Paint()..color = const Color(0xFF3E2A1A).withValues(alpha: 0.18));
    final rnd = Random(11);
    final dust = Paint()
      ..color = const Color(0xFFD7B98E).withValues(alpha: 0.35);
    for (var i = 0; i < 40; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = size.height * (0.5 + 0.5 * rnd.nextDouble()) -
          ((t * 3 + rnd.nextDouble()) % 1.0) * 80;
      canvas.drawCircle(Offset(x, y), 2 + rnd.nextDouble() * 4, dust);
    }
  }

  void _fire(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              const Color(0xFFFF6A00).withValues(alpha: 0.55),
              Colors.transparent,
            ],
          ).createShader(Offset.zero & size));
    final rnd = Random(5);
    for (var i = 0; i < 28; i++) {
      final x = rnd.nextDouble() * size.width;
      final flick = 0.6 + 0.4 * sin(t * 40 + i);
      final r = (10 + rnd.nextDouble() * 22) * flick;
      final y =
          size.height - (rnd.nextDouble() * 0.25 * size.height) * (0.4 + t);
      canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..color = Color.lerp(const Color(0xFFFFD54F),
                    const Color(0xFFFF3D00), rnd.nextDouble())!
                .withValues(alpha: 0.55));
    }
  }

  @override
  bool shouldRepaint(covariant DisasterEffectPainter old) => old.t != t;
}
