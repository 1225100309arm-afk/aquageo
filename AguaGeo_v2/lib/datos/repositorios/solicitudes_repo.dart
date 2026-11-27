import 'package:supabase_flutter/supabase_flutter.dart';

import '../modelos/solicitud.dart';

class SolicitudesRepo {
  SolicitudesRepo(this._db);
  final SupabaseClient _db;

  /// Lista en TIEMPO REAL de las solicitudes del usuario.
  Stream<List<Solicitud>> mias(String usuarioId) => _db
      .from('solicitudes')
      .stream(primaryKey: ['id'])
      .eq('usuario_id', usuarioId)
      .order('creado_en')
      .map((filas) => filas.map(Solicitud.desdeMapa).toList());

  Future<Solicitud> crear({
    required String usuarioId,
    required TipoSolicitud tipo,
    required String direccion,
    required String notas,
    double? lat,
    double? lng,
  }) async {
    final m = await _db
        .from('solicitudes')
        .insert({
          'usuario_id': usuarioId,
          'tipo': tipo.name,
          'direccion': direccion.trim(),
          'notas': notas.trim(),
          'lat': lat,
          'lng': lng,
        })
        .select()
        .single();
    return Solicitud.desdeMapa(m);
  }

  Future<void> responder(String id, String respuesta) =>
      _db.rpc('responder_solicitud', params: {'p_id': id, 'p_respuesta': respuesta});

  // ------------------------------------------------------------ admin

  Future<List<Solicitud>> todas({EstadoSolicitud? estado}) async {
    var q = _db.from('solicitudes').select('*, perfiles!solicitudes_usuario_id_fkey(contrato, familia)');
    if (estado != null) q = q.eq('estado', estado.valor);
    final filas = await q.order('creado_en', ascending: false);
    return filas.map(Solicitud.desdeMapa).toList();
  }

  Future<void> revisar(String id, EstadoSolicitud estado, String comentario) => _db.rpc(
        'revisar_solicitud',
        params: {'p_id': id, 'p_estado': estado.valor, 'p_comentario': comentario},
      );
}
