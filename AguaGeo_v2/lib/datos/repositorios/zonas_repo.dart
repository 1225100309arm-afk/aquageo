import 'package:supabase_flutter/supabase_flutter.dart';

import '../modelos/zona.dart';

class ZonasRepo {
  ZonasRepo(this._db);
  final SupabaseClient _db;

  Future<List<Zona>> todas({bool soloActivas = true}) async {
    var q = _db.from('zonas').select();
    if (soloActivas) q = q.eq('activa', true);
    final filas = await q.order('municipio').order('tipo').order('nombre');
    return filas.map(Zona.desdeMapa).toList();
  }

  Future<void> crear({
    required String municipio,
    required TipoZona tipo,
    required String nombre,
    required double lat,
    required double lng,
  }) async {
    await _db.from('zonas').insert({
      'municipio': municipio,
      'tipo': tipo.name,
      'nombre': nombre.trim(),
      'lat': lat,
      'lng': lng,
    });
  }

  Future<void> mover(String id, double lat, double lng) =>
      _db.from('zonas').update({'lat': lat, 'lng': lng}).eq('id', id);

  Future<void> activar(String id, bool activa) =>
      _db.from('zonas').update({'activa': activa}).eq('id', id);
}
