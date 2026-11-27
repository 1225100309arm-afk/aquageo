import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../estado/app_scope.dart';
import '../widgets/gota_animada.dart';
import 'raiz.dart';

/// Pantalla de carga: la gota se llena mientras se conecta con Supabase y,
/// al terminar, entra automáticamente al sistema.
class SplashVista extends StatefulWidget {
  const SplashVista({super.key});
  @override
  State<SplashVista> createState() => _SplashVistaState();
}

class _SplashVistaState extends State<SplashVista> with TickerProviderStateMixin {
  late final AnimationController _llenado =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
  late final AnimationController _entrada =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void initState() {
    super.initState();
    _arrancar();
  }

  Future<void> _arrancar() async {
    final sesion = AppScope.leer(context);
    final carga = sesion.cargar().catchError((_) {});
    await Future.wait([
      _llenado.animateTo(1, curve: Curves.easeInOutCubic),
      carga,
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (_, __, ___) => const Raiz(),
        transitionsBuilder: (_, a, __, c) => FadeTransition(
          opacity: a,
          child: ScaleTransition(scale: Tween(begin: 1.04, end: 1.0).animate(a), child: c),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _llenado.dispose();
    _entrada.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aparecer = CurvedAnimation(parent: _entrada, curve: Curves.easeOutBack);
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppTema.gradiente),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(scale: aparecer, child: GotaAnimada(tamano: 150, progreso: _llenado)),
            const SizedBox(height: 36),
            FadeTransition(
              opacity: _entrada,
              child: const Column(
                children: [
                  Text(
                    'AquaGeo',
                    style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800, letterSpacing: -1),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Agua potable · Dolores Hidalgo y San Miguel de Allende',
                    style: TextStyle(color: Colors.white70, fontSize: 13.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            AnimatedBuilder(
              animation: _llenado,
              builder: (_, __) => Text(
                '${(_llenado.value * 100).round()}%',
                style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
