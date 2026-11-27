import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Gota de agua que se llena con olas animadas. Se usa en la pantalla de carga.
class GotaAnimada extends StatefulWidget {
  const GotaAnimada({super.key, this.tamano = 170, this.progreso});

  final double tamano;

  /// Nivel de llenado de 0 a 1 (si es null se anima solo).
  final Animation<double>? progreso;

  @override
  State<GotaAnimada> createState() => _GotaAnimadaState();
}

class _GotaAnimadaState extends State<GotaAnimada> with SingleTickerProviderStateMixin {
  late final AnimationController _ola =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _ola.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_ola, if (widget.progreso != null) widget.progreso!]),
      builder: (_, __) => CustomPaint(
        size: Size(widget.tamano, widget.tamano * 1.28),
        painter: _PintorGota(fase: _ola.value, nivel: widget.progreso?.value ?? 0.6),
      ),
    );
  }
}

class _PintorGota extends CustomPainter {
  _PintorGota({required this.fase, required this.nivel});
  final double fase;
  final double nivel;

  Path _gota(Size s) {
    final w = s.width, h = s.height;
    return Path()
      ..moveTo(w / 2, 0)
      ..cubicTo(w * 0.62, h * 0.18, w, h * 0.42, w, h * 0.64)
      ..cubicTo(w, h * 0.86, w * 0.78, h, w / 2, h)
      ..cubicTo(w * 0.22, h, 0, h * 0.86, 0, h * 0.64)
      ..cubicTo(0, h * 0.42, w * 0.38, h * 0.18, w / 2, 0)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size s) {
    final gota = _gota(s);

    // Brillo exterior.
    canvas.drawPath(
      gota.shift(const Offset(0, 6)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    // Vidrio.
    canvas.drawPath(gota, Paint()..color = Colors.white.withValues(alpha: 0.16));

    canvas.save();
    canvas.clipPath(gota);
    final base = s.height * (1 - nivel.clamp(0.0, 1.0));
    for (var capa = 0; capa < 2; capa++) {
      final ola = Path()..moveTo(0, s.height);
      final amp = 7.0 + capa * 3;
      final desfase = fase * 2 * math.pi + capa * math.pi * 0.8;
      for (double x = 0; x <= s.width; x += 2) {
        final y = base + math.sin(x / s.width * 2 * math.pi + desfase) * amp + capa * 6;
        ola.lineTo(x, y);
      }
      ola
        ..lineTo(s.width, s.height)
        ..close();
      canvas.drawPath(
        ola,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: capa == 0
                ? [const Color(0xCC7DD3FC), const Color(0xCC0EA5E9)]
                : [const Color(0xFF38BDF8), const Color(0xFF0369A1)],
          ).createShader(Offset.zero & s),
      );
    }
    canvas.restore();

    // Borde y reflejo.
    canvas.drawPath(
      gota,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withValues(alpha: 0.85),
    );
    final reflejo = Path()
      ..moveTo(s.width * 0.28, s.height * 0.55)
      ..quadraticBezierTo(s.width * 0.24, s.height * 0.75, s.width * 0.36, s.height * 0.86);
    canvas.drawPath(
      reflejo,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 6
        ..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_PintorGota old) => old.fase != fase || old.nivel != nivel;
}
