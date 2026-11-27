import '_json.dart';

enum TipoSolicitud { pipa, toma, reconexion }

extension TipoSolicitudX on TipoSolicitud {
  String get etiqueta => switch (this) {
        TipoSolicitud.pipa => 'Pipa de agua',
        TipoSolicitud.toma => 'Nueva toma',
        TipoSolicitud.reconexion => 'Reconexión',
      };

  String get descripcion => switch (this) {
        TipoSolicitud.pipa => 'Entrega de agua a domicilio',
        TipoSolicitud.toma => 'Instalación de toma domiciliaria',
        TipoSolicitud.reconexion => 'Restablecer el servicio',
      };
}

enum EstadoSolicitud { pendienteRevision, infoRequerida, aprobada, rechazada, enProceso, completada }

extension EstadoSolicitudX on EstadoSolicitud {
  String get valor => switch (this) {
        EstadoSolicitud.pendienteRevision => 'pendiente_revision',
        EstadoSolicitud.infoRequerida => 'info_requerida',
        EstadoSolicitud.aprobada => 'aprobada',
        EstadoSolicitud.rechazada => 'rechazada',
        EstadoSolicitud.enProceso => 'en_proceso',
        EstadoSolicitud.completada => 'completada',
      };

  String get etiqueta => switch (this) {
        EstadoSolicitud.pendienteRevision => 'Pendiente de revisión',
        EstadoSolicitud.infoRequerida => 'Información requerida',
        EstadoSolicitud.aprobada => 'Aprobada',
        EstadoSolicitud.rechazada => 'Rechazada',
        EstadoSolicitud.enProceso => 'En proceso',
        EstadoSolicitud.completada => 'Completada',
      };

  bool get abierta =>
      this == EstadoSolicitud.pendienteRevision || this == EstadoSolicitud.infoRequerida;

  static EstadoSolicitud desde(String v) =>
      EstadoSolicitud.values.firstWhere((e) => e.valor == v, orElse: () => EstadoSolicitud.pendienteRevision);
}

class Solicitud {
  const Solicitud({
    required this.id,
    required this.usuarioId,
    required this.folio,
    required this.tipo,
    required this.direccion,
    required this.notas,
    required this.estado,
    required this.creadoEn,
    required this.actualizadoEn,
    this.lat,
    this.lng,
    this.comentarioAdmin,
    this.respuestaUsuario,
    this.contrato,
    this.familia,
  });

  final String id;
  final String usuarioId;
  final String folio;
  final TipoSolicitud tipo;
  final String direccion;
  final String notas;
  final EstadoSolicitud estado;
  final DateTime creadoEn;
  final DateTime actualizadoEn;
  final double? lat;
  final double? lng;
  final String? comentarioAdmin;
  final String? respuestaUsuario;
  // Solo en la vista de administrador (join con perfiles).
  final String? contrato;
  final String? familia;

  factory Solicitud.desdeMapa(Map<String, dynamic> m) {
    final perfil = m['perfiles'] as Map<String, dynamic>?;
    return Solicitud(
      id: m['id'] as String,
      usuarioId: m['usuario_id'] as String,
      folio: m['folio'] as String,
      tipo: TipoSolicitud.values.byName(m['tipo'] as String),
      direccion: m['direccion'] as String,
      notas: m['notas'] as String? ?? '',
      estado: EstadoSolicitudX.desde(m['estado'] as String),
      creadoEn: aFecha(m['creado_en']),
      actualizadoEn: aFecha(m['actualizado_en']),
      lat: aDoubleONulo(m['lat']),
      lng: aDoubleONulo(m['lng']),
      comentarioAdmin: m['comentario_admin'] as String?,
      respuestaUsuario: m['respuesta_usuario'] as String?,
      contrato: perfil?['contrato'] as String?,
      familia: perfil?['familia'] as String?,
    );
  }
}
