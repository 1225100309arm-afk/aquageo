import 'package:supabase_flutter/supabase_flutter.dart';

import '../modelos/notificacion.dart';

class NotificacionesRepo {
  NotificacionesRepo(this._db);
  final SupabaseClient _db;

  /// Notificaciones en TIEMPO REAL (Supabase Realtime).
  Stream<List<Notificacion>> mias(String usuarioId) => _db
      .from('notificaciones')
      .stream(primaryKey: ['id'])
      .eq('usuario_id', usuarioId)
      .order('creado_en')
      .map((filas) => filas.map(Notificacion.desdeMapa).toList());

  Future<void> marcarLeida(String id) => _db.from('notificaciones').update({'leida': true}).eq('id', id);

  Future<void> marcarTodas(String usuarioId) => _db
      .from('notificaciones')
      .update({'leida': true})
      .eq('usuario_id', usuarioId)
      .eq('leida', false);
}
