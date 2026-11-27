import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../datos/modelos/finanzas.dart';
import '../datos/modelos/reporte.dart';
import '../datos/modelos/solicitud.dart';
import '../datos/modelos/zona.dart';

/// Iconografía y colores coherentes en toda la app.
class Iconos {
  Iconos._();

  static IconData solicitud(TipoSolicitud t) => switch (t) {
        TipoSolicitud.pipa => Icons.local_shipping_rounded,
        TipoSolicitud.toma => Icons.plumbing_rounded,
        TipoSolicitud.reconexion => Icons.power_rounded,
      };

  static Color colorSolicitud(EstadoSolicitud e) => switch (e) {
        EstadoSolicitud.pendienteRevision => AppTema.alerta,
        EstadoSolicitud.infoRequerida => AppTema.violeta,
        EstadoSolicitud.aprobada => AppTema.exito,
        EstadoSolicitud.rechazada => AppTema.peligro,
        EstadoSolicitud.enProceso => AppTema.info,
        EstadoSolicitud.completada => AppTema.exito,
      };

  static Color colorReporte(EstadoReporte e) => switch (e) {
        EstadoReporte.recibido => AppTema.alerta,
        EstadoReporte.enAtencion => AppTema.info,
        EstadoReporte.atendido => AppTema.exito,
      };

  static Color colorPago(EstadoPago e) => switch (e) {
        EstadoPago.confirmado => AppTema.exito,
        EstadoPago.fallido => AppTema.peligro,
        _ => AppTema.alerta,
      };

  static Color colorTransferencia(EstadoTransferencia e) => switch (e) {
        EstadoTransferencia.completada => AppTema.exito,
        EstadoTransferencia.fallida => AppTema.peligro,
        _ => AppTema.alerta,
      };

  static IconData zona(TipoZona t) => switch (t) {
        TipoZona.urbana => Icons.location_city_rounded,
        TipoZona.colonia => Icons.holiday_village_rounded,
        TipoZona.comunidad => Icons.cottage_rounded,
        TipoZona.rancheria => Icons.agriculture_rounded,
      };

  static Color colorZona(TipoZona t) => switch (t) {
        TipoZona.urbana => AppTema.primario,
        TipoZona.colonia => AppTema.info,
        TipoZona.comunidad => AppTema.acento,
        TipoZona.rancheria => AppTema.alerta,
      };

  static IconData notificacion(String tipo) => switch (tipo) {
        'solicitud' => Icons.assignment_rounded,
        'reporte' => Icons.water_damage_rounded,
        'pago' => Icons.receipt_long_rounded,
        'transferencia' => Icons.swap_horiz_rounded,
        _ => Icons.campaign_rounded,
      };

  static Color colorNotificacion(String tipo) => switch (tipo) {
        'solicitud' => AppTema.violeta,
        'reporte' => AppTema.peligro,
        'pago' => AppTema.exito,
        'transferencia' => AppTema.info,
        _ => AppTema.primario,
      };
}
