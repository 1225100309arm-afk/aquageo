import 'package:flutter/widgets.dart';

import 'sesion.dart';

/// Entrega la [Sesion] a todo el árbol de widgets.
class AppScope extends InheritedNotifier<Sesion> {
  const AppScope({super.key, required Sesion sesion, required super.child}) : super(notifier: sesion);

  /// Dentro de build: redibuja cuando la sesión cambia.
  static Sesion of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Dentro de callbacks: no se suscribe a cambios.
  static Sesion leer(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
