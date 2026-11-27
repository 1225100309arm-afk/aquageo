import '_json.dart';

class Notificacion {
  const Notificacion({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.cuerpo,
    required this.leida,
    required this.creadoEn,
  });

  final String id;
  final String tipo;
  final String titulo;
  final String cuerpo;
  final bool leida;
  final DateTime creadoEn;

  factory Notificacion.desdeMapa(Map<String, dynamic> m) => Notificacion(
        id: m['id'] as String,
        tipo: m['tipo'] as String,
        titulo: m['titulo'] as String,
        cuerpo: m['cuerpo'] as String? ?? '',
        leida: m['leida'] as bool? ?? false,
        creadoEn: aFecha(m['creado_en']),
      );
}

class ResumenAdmin {
  const ResumenAdmin({
    required this.clientes,
    required this.conAdeudo,
    required this.porCobrar,
    required this.recaudado,
    required this.pagos,
    required this.solicitudesRevision,
    required this.reportesAbiertos,
    required this.transferencias,
  });

  final int clientes;
  final int conAdeudo;
  final double porCobrar;
  final double recaudado;
  final int pagos;
  final int solicitudesRevision;
  final int reportesAbiertos;
  final int transferencias;

  double get avanceCobranza {
    final total = porCobrar + recaudado;
    return total <= 0 ? 0 : recaudado / total;
  }

  factory ResumenAdmin.desdeMapa(Map<String, dynamic> m) => ResumenAdmin(
        clientes: (m['clientes'] as num).toInt(),
        conAdeudo: (m['con_adeudo'] as num).toInt(),
        porCobrar: aDouble(m['por_cobrar']),
        recaudado: aDouble(m['recaudado']),
        pagos: (m['pagos'] as num).toInt(),
        solicitudesRevision: (m['solicitudes_revision'] as num).toInt(),
        reportesAbiertos: (m['reportes_abiertos'] as num).toInt(),
        transferencias: (m['transferencias'] as num).toInt(),
      );
}

class EntradaBitacora {
  const EntradaBitacora({
    required this.id,
    required this.accion,
    required this.tabla,
    required this.detalle,
    required this.creadoEn,
  });

  final int id;
  final String accion;
  final String tabla;
  final Map<String, dynamic> detalle;
  final DateTime creadoEn;

  factory EntradaBitacora.desdeMapa(Map<String, dynamic> m) => EntradaBitacora(
        id: (m['id'] as num).toInt(),
        accion: m['accion'] as String,
        tabla: m['tabla'] as String,
        detalle: (m['detalle'] as Map?)?.cast<String, dynamic>() ?? const {},
        creadoEn: aFecha(m['creado_en']),
      );
}
