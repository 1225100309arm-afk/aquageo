import 'dart:async';

import 'package:uuid/uuid.dart';

import '../config/pagos_config.dart';
import '../core/errores.dart';
import '../datos/modelos/finanzas.dart';
import '../datos/repositorios/cuenta_repo.dart';
import 'pasarela_pagos.dart';

/// Orquesta un pago completo, a prueba de duplicados:
///  1. Crea el intento en la base (el MONTO lo calcula el servidor).
///  2. Cobra en la pasarela con la misma clave de idempotencia.
///  3. Confirma (o marca fallido) en la base.
/// Si la red falla, reintenta con espera exponencial SIN cambiar la clave.
class ProcesadorPagos {
  ProcesadorPagos(this._repo, this._pasarela);
  final CuentaRepo _repo;
  final PasarelaPagos _pasarela;

  /// Clave nueva por cada intento de pago que inicia el usuario.
  static String nuevaClave() => const Uuid().v4();

  Future<Pago> pagarSaldo({required MetodoPago metodo, required String clave}) async {
    final intento = await _reintentar(() => _repo.crearIntento(clave, metodo.descripcion));
    if (intento.estado == EstadoPago.confirmado) return intento; // ya se había cobrado

    final ResultadoCobro r;
    try {
      r = await _reintentar(() => _pasarela.cobrar(
            token: metodo.token ?? '',
            monto: intento.monto,
            claveIdempotencia: clave,
            folio: intento.folio,
          ));
    } catch (e) {
      await _repo.marcarFallido(intento.id, mensajeError(e)).catchError((_) {});
      rethrow;
    }

    if (!r.aprobado) {
      await _repo.marcarFallido(intento.id, r.motivo ?? 'Rechazado');
      throw ErrorApp(r.motivo ?? 'El pago fue rechazado.');
    }
    return _reintentar(() => _repo.confirmar(intento.id, r.referencia));
  }

  Future<Transferencia> transferir({
    required String clave,
    required double monto,
    required String clabe,
    required String beneficiario,
    required String concepto,
  }) async {
    final t = await _reintentar(() => _repo.crearTransferencia(
          clave: clave,
          monto: monto,
          clabe: clabe,
          beneficiario: beneficiario,
          concepto: concepto,
        ));
    if (t.estado == EstadoTransferencia.completada || t.estado == EstadoTransferencia.fallida) return t;
    try {
      final r = await _reintentar(() => _pasarela.transferir(
            monto: t.monto,
            clabe: t.clabeDestino,
            beneficiario: t.beneficiario,
            concepto: t.concepto,
            claveIdempotencia: clave,
          ));
      return await _reintentar(() => _repo.completarTransferencia(t.id, r.referencia, r.aprobado, error: r.motivo));
    } catch (e) {
      return _repo.completarTransferencia(t.id, '', false, error: mensajeError(e));
    }
  }

  Future<T> _reintentar<T>(Future<T> Function() accion) async {
    var intento = 0;
    while (true) {
      try {
        return await accion().timeout(PagosConfig.tiempoLimite);
      } catch (e) {
        intento++;
        if (!esReintentable(e) || intento >= PagosConfig.maxReintentos) rethrow;
        await Future<void>.delayed(Duration(seconds: 1 << (intento - 1)));
      }
    }
  }
}
