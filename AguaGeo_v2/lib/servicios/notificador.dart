import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Muestra los avisos como notificación del celular (en la barra de arriba),
/// aunque la app esté minimizada.
class Notificador {
  Notificador._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _listo = false;
  static int _id = 0;

  static const _canal = AndroidNotificationDetails(
    'avisos_aquageo',
    'Avisos de AquaGeo',
    channelDescription: 'Pagos, solicitudes, reportes y avisos del organismo',
    importance: Importance.max,
    priority: Priority.high,
    color: Color(0xFF0284C7),
    icon: '@mipmap/ic_launcher',
  );

  static Future<void> iniciar() async {
    if (_listo || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _plugin.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _listo = true;
    } catch (_) {
      // Si el celular no deja notificaciones, la app sigue funcionando normal.
    }
  }

  static Future<void> mostrar(String titulo, String cuerpo) async {
    if (!_listo) return;
    try {
      await _plugin.show(_id++, titulo, cuerpo, const NotificationDetails(android: _canal));
    } catch (_) {}
  }
}
