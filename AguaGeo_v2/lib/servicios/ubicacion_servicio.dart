import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../core/errores.dart';

/// Geolocalización en tiempo real con permisos bien manejados.
class UbicacionServicio {
  static const _ajustes = LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 3);

  /// Pide permisos si hace falta. Lanza [ErrorApp] con un mensaje claro si no se puede.
  static Future<void> asegurarPermiso() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const ErrorApp('Activa la ubicación (GPS) de tu teléfono.');
    }
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied) {
      throw const ErrorApp('Necesitamos tu ubicación para marcar el reporte en el mapa.');
    }
    if (permiso == LocationPermission.deniedForever) {
      throw const ErrorApp('La ubicación está bloqueada. Actívala en Ajustes > Aplicaciones > AquaGeo.');
    }
  }

  static Future<Position> actual() async {
    await asegurarPermiso();
    return Geolocator.getCurrentPosition(locationSettings: _ajustes);
  }

  /// Flujo continuo de posiciones mientras la pantalla esté abierta.
  static Stream<Position> seguir() async* {
    await asegurarPermiso();
    yield* Geolocator.getPositionStream(locationSettings: _ajustes);
  }

  static Future<void> abrirAjustes() => Geolocator.openAppSettings();

  static double distanciaMetros(double lat1, double lng1, double lat2, double lng2) =>
      Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
}
