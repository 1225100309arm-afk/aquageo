import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/errores.dart';
import '../modelos/finanzas.dart';

/// Recibos, métodos de pago, pagos y transferencias del usuario.
class CuentaRepo {
  CuentaRepo(this._db);
  final SupabaseClient _db;

  Future<List<Factura>> facturas(String usuarioId) async {
    final filas = await _db
        .from('facturas')
        .select()
        .eq('usuario_id', usuarioId)
        .order('creado_en', ascending: false);
    return filas.map(Factura.desdeMapa).toList();
  }

  Future<List<MetodoPago>> metodos(String usuarioId) async {
    final filas = await _db.from('metodos_pago').select().eq('usuario_id', usuarioId).order('creado_en');
    return filas.map(MetodoPago.desdeMapa).toList();
  }

  Future<MetodoPago> agregarMetodo({
    required String usuarioId,
    required String marca,
    required String ultimos4,
    required String token,
  }) async {
    final m = await _db
        .from('metodos_pago')
        .insert({'usuario_id': usuarioId, 'marca': marca, 'ultimos4': ultimos4, 'token_pasarela': token})
        .select()
        .single();
    return MetodoPago.desdeMapa(m);
  }

  Future<void> eliminarMetodo(String id) => _db.from('metodos_pago').delete().eq('id', id);

  Future<List<Pago>> pagos(String usuarioId) async {
    final filas =
        await _db.from('pagos').select().eq('usuario_id', usuarioId).order('creado_en', ascending: false);
    return filas.map(Pago.desdeMapa).toList();
  }

  // ---- Pagos (las reglas viven en funciones SQL; ver supabase/esquema.sql)

  Future<Pago> crearIntento(String clave, String descripcionMetodo) async {
    final m = await _db.rpc('crear_intento_pago',
        params: {'p_clave': clave, 'p_descripcion_metodo': descripcionMetodo});
    return Pago.desdeMapa(m as Map<String, dynamic>);
  }

  Future<Pago> confirmar(String pagoId, String referencia) async {
    final m = await _db.rpc('confirmar_pago', params: {'p_pago': pagoId, 'p_referencia': referencia});
    return Pago.desdeMapa(m as Map<String, dynamic>);
  }

  Future<void> marcarFallido(String pagoId, String error) =>
      _db.rpc('marcar_pago_fallido', params: {'p_pago': pagoId, 'p_error': error});

  // ---- Pago por transferencia a la cuenta del organismo

  Future<ConfigPago?> configPago() async {
    final m = await _db.from('configuracion_pago').select().maybeSingle();
    return m == null ? null : ConfigPago.desdeMapa(m);
  }

  /// Sube la foto del comprobante y registra el pago como "Por verificar".
  Future<Pago> registrarPagoTransferencia({
    required String usuarioId,
    required String clave,
    required String referencia,
    required Uint8List comprobante,
  }) async {
    final ruta = '$usuarioId/comprobantes/${const Uuid().v4()}.jpg';
    await _db.storage.from('evidencias').uploadBinary(
          ruta,
          comprobante,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    final m = await _db.rpc('registrar_pago_transferencia',
        params: {'p_clave': clave, 'p_referencia': referencia, 'p_comprobante': ruta});
    return Pago.desdeMapa(m as Map<String, dynamic>);
  }

  /// Pide a la Edge Function "mercadopago" el enlace de pago (el token vive en Supabase).
  Future<String> crearCobroMercadoPago(String clave) async {
    final r = await _db.functions.invoke('mercadopago', body: {'clave': clave});
    final data = r.data;
    final m = data is Map ? data.cast<String, dynamic>() : <String, dynamic>{};
    if (m['error'] != null) throw ErrorApp(m['error'] as String);
    final url = m['url'] as String?;
    if (url == null) throw const ErrorApp('No se pudo crear el pago. Intenta de nuevo.');
    return url;
  }

  // ---- Transferencias

  Future<List<Transferencia>> transferencias(String usuarioId) async {
    final filas = await _db
        .from('transferencias')
        .select()
        .eq('usuario_id', usuarioId)
        .order('creado_en', ascending: false);
    return filas.map(Transferencia.desdeMapa).toList();
  }

  Future<Transferencia> crearTransferencia({
    required String clave,
    required double monto,
    required String clabe,
    required String beneficiario,
    required String concepto,
  }) async {
    final m = await _db.rpc('crear_transferencia', params: {
      'p_clave': clave,
      'p_monto': monto,
      'p_clabe': clabe,
      'p_beneficiario': beneficiario,
      'p_concepto': concepto,
    });
    return Transferencia.desdeMapa(m as Map<String, dynamic>);
  }

  Future<Transferencia> completarTransferencia(String id, String referencia, bool ok, {String? error}) async {
    final m = await _db.rpc('completar_transferencia',
        params: {'p_id': id, 'p_referencia': referencia, 'p_ok': ok, 'p_error': error});
    return Transferencia.desdeMapa(m as Map<String, dynamic>);
  }
}
