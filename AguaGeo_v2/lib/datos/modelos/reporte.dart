import '_json.dart';

enum EstadoReporte { recibido, enAtencion, atendido }

extension EstadoReporteX on EstadoReporte {
  String get valor => switch (this) {
        EstadoReporte.recibido => 'recibido',
        EstadoReporte.enAtencion => 'en_atencion',
        EstadoReporte.atendido => 'atendido',
      };

  String get etiqueta => switch (this) {
        EstadoReporte.recibido => 'Recibido',
        EstadoReporte.enAtencion => 'En atención',
        EstadoReporte.atendido => 'Atendido',
      };

  static EstadoReporte desde(String v) =>
      EstadoReporte.values.firstWhere((e) => e.valor == v, orElse: () => EstadoReporte.recibido);
}

class Reporte {
  const Reporte({
    required this.id,
    required this.usuarioId,
    required this.folio,
    required this.descripcion,
    required this.lat,
    required this.lng,
    required this.estado,
    required this.creadoEn,
    this.precisionM,
    this.zonaId,
    this.notaAdmin,
    this.fotos = const [],
    this.contrato,
    this.familia,
  });

  final String id;
  final String usuarioId;
  final String folio;
  final String descripcion;
  final double lat;
  final double lng;
  final EstadoReporte estado;
  final DateTime creadoEn;
  final double? precisionM;
  final String? zonaId;
  final String? notaAdmin;

  /// Rutas dentro del bucket "evidencias".
  final List<String> fotos;
  final String? contrato;
  final String? familia;

  factory Reporte.desdeMapa(Map<String, dynamic> m) {
    final perfil = m['perfiles'] as Map<String, dynamic>?;
    final fotos = (m['reporte_fotos'] as List<dynamic>? ?? [])
        .map((f) => (f as Map<String, dynamic>)['ruta'] as String)
        .toList();
    return Reporte(
      id: m['id'] as String,
      usuarioId: m['usuario_id'] as String,
      folio: m['folio'] as String,
      descripcion: m['descripcion'] as String,
      lat: aDouble(m['lat']),
      lng: aDouble(m['lng']),
      estado: EstadoReporteX.desde(m['estado'] as String),
      creadoEn: aFecha(m['creado_en']),
      precisionM: aDoubleONulo(m['precision_m']),
      zonaId: m['zona_id'] as String?,
      notaAdmin: m['nota_admin'] as String?,
      fotos: fotos,
      contrato: perfil?['contrato'] as String?,
      familia: perfil?['familia'] as String?,
    );
  }
}
