import 'package:supabase_flutter/supabase_flutter.dart';

import '../modelos/finanzas.dart';
import '../modelos/notificacion.dart';
import '../modelos/perfil.dart';

/// Operaciones exclusivas del administrador (protegidas también en el servidor).
class AdminRepo {
  AdminRepo(this._db);
  final SupabaseClient _db;

  Future<ResumenAdmin> resumen() async =>
      ResumenAdmin.desdeMapa(await _db.rpc('resumen_admin') as Map<String, dynamic>);

  Future<List<Perfil>> clientes() async {
    final filas = await _db.from('perfiles').select().eq('rol', 'cliente').order('contrato');
    return filas.map(Perfil.desdeMapa).toList();
  }

  Future<List<Factura>> facturasDe(String usuarioId) async {
    final filas =
        await _db.from('facturas').select().eq('usuario_id', usuarioId).order('creado_en', ascending: false);
    return filas.map(Factura.desdeMapa).toList();
  }

  Future<List<Pago>> pagos() async {
    final filas = await _db
        .from('pagos')
        .select('*, perfiles(contrato, familia)')
        .order('creado_en', ascending: false)
        .limit(200);
    return filas.map(Pago.desdeMapa).toList();
  }

  Future<List<Pago>> pagosPorVerificar() async {
    final filas = await _db
        .from('pagos')
        .select('*, perfiles(contrato, familia)')
        .eq('metodo', 'transferencia')
        .eq('estado', 'pendiente')
        .order('creado_en');
    return filas.map(Pago.desdeMapa).toList();
  }

  Future<void> verificarPago(String pagoId, bool aprobar, {String? motivo}) => _db.rpc(
        'verificar_pago_transferencia',
        params: {'p_pago': pagoId, 'p_aprobar': aprobar, 'p_motivo': motivo},
      );

  Future<ConfigPago?> configPago() async {
    final m = await _db.from('configuracion_pago').select().maybeSingle();
    return m == null ? null : ConfigPago.desdeMapa(m);
  }

  Future<void> guardarConfigPago({required String banco, required String beneficiario, required String clabe}) =>
      _db.from('configuracion_pago').upsert({
        'id': 1,
        'banco': banco.trim(),
        'beneficiario': beneficiario.trim(),
        'clabe': clabe,
        'actualizado_en': DateTime.now().toUtc().toIso8601String(),
      });

  Future<void> generarFactura(String usuarioId, String periodo, double consumo, double monto) =>
      _db.rpc('generar_factura', params: {
        'p_usuario': usuarioId,
        'p_periodo': periodo,
        'p_consumo': consumo,
        'p_monto': monto,
      });

  Future<void> pagoEnCaja(String usuarioId) => _db.rpc('registrar_pago_caja', params: {'p_usuario': usuarioId});

  Future<int> enviarAviso(String titulo, String cuerpo, {String? zonaId}) async =>
      (await _db.rpc('enviar_aviso', params: {'p_titulo': titulo, 'p_cuerpo': cuerpo, 'p_zona': zonaId}) as num)
          .toInt();

  Future<List<EntradaBitacora>> bitacora() async {
    final filas = await _db.from('bitacora').select().order('creado_en', ascending: false).limit(150);
    return filas.map(EntradaBitacora.desdeMapa).toList();
  }
}
