import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../modelos/reporte.dart';

class ReportesRepo {
  ReportesRepo(this._db);
  final SupabaseClient _db;
  static const bucket = 'evidencias';

  static const _select = '*, reporte_fotos(ruta), perfiles(contrato, familia)';

  Future<List<Reporte>> mios(String usuarioId) async {
    final filas = await _db
        .from('reportes')
        .select(_select)
        .eq('usuario_id', usuarioId)
        .order('creado_en', ascending: false);
    return filas.map(Reporte.desdeMapa).toList();
  }

  /// Crea el reporte y sube cada foto a Storage en la carpeta del usuario.
  Future<Reporte> crear({
    required String usuarioId,
    required String descripcion,
    required double lat,
    required double lng,
    double? precisionM,
    String? zonaId,
    required List<Uint8List> fotos,
  }) async {
    final m = await _db
        .from('reportes')
        .insert({
          'usuario_id': usuarioId,
          'descripcion': descripcion.trim(),
          'lat': lat,
          'lng': lng,
          'precision_m': precisionM,
          'zona_id': zonaId,
        })
        .select('id')
        .single();
    final reporteId = m['id'] as String;

    for (final bytes in fotos) {
      final ruta = '$usuarioId/$reporteId/${const Uuid().v4()}.jpg';
      await _db.storage.from(bucket).uploadBinary(
            ruta,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: false),
          );
      await _db.from('reporte_fotos').insert({'reporte_id': reporteId, 'ruta': ruta});
    }

    final completo = await _db.from('reportes').select(_select).eq('id', reporteId).single();
    return Reporte.desdeMapa(completo);
  }

  /// Enlace temporal (1 hora) para ver una foto privada.
  Future<String> urlFoto(String ruta) => _db.storage.from(bucket).createSignedUrl(ruta, 3600);

  // ------------------------------------------------------------ admin

  Future<List<Reporte>> todos() async {
    final filas = await _db.from('reportes').select(_select).order('creado_en', ascending: false);
    return filas.map(Reporte.desdeMapa).toList();
  }

  Future<void> cambiarEstado(String id, EstadoReporte estado, {String? nota}) =>
      _db.from('reportes').update({
        'estado': estado.valor,
        if (nota != null && nota.trim().isNotEmpty) 'nota_admin': nota.trim(),
      }).eq('id', id);
}
