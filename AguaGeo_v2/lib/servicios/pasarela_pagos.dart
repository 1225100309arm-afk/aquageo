import 'dart:convert';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/pagos_config.dart';
import '../core/errores.dart';
import '../core/validadores.dart';

/// Resultado de tokenizar una tarjeta: la app NUNCA guarda el número completo.
class TarjetaTokenizada {
  const TarjetaTokenizada({required this.token, required this.marca, required this.ultimos4});
  final String token;
  final String marca;
  final String ultimos4;
}

class ResultadoCobro {
  const ResultadoCobro({required this.aprobado, required this.referencia, this.motivo});
  final bool aprobado;
  final String referencia;
  final String? motivo;
}

/// Contrato que cumple cualquier pasarela (sandbox, Stripe, Mercado Pago, Conekta...).
abstract class PasarelaPagos {
  Future<TarjetaTokenizada> tokenizar({
    required String numero,
    required int mes,
    required int anio,
    required String cvv,
    required String titular,
  });

  /// Cobra [monto] con el [token]. La [claveIdempotencia] garantiza que reintentar
  /// NUNCA genere un segundo cargo.
  Future<ResultadoCobro> cobrar({
    required String token,
    required double monto,
    required String claveIdempotencia,
    required String folio,
  });

  /// Envía una transferencia SPEI a una CLABE.
  Future<ResultadoCobro> transferir({
    required double monto,
    required String clabe,
    required String beneficiario,
    required String concepto,
    required String claveIdempotencia,
  });

  static PasarelaPagos crear(SupabaseClient db) =>
      PagosConfig.esSandbox ? PasarelaSandbox() : PasarelaEdgeFunction(db);
}

/// Simulador para pruebas: no mueve dinero real.
/// Tarjetas de prueba: 4242 4242 4242 4242 (aprobada) · 4000 0000 0000 0002 (rechazada).
class PasarelaSandbox implements PasarelaPagos {
  final _azar = Random();
  final Map<String, ResultadoCobro> _vistos = {};

  @override
  Future<TarjetaTokenizada> tokenizar({
    required String numero,
    required int mes,
    required int anio,
    required String cvv,
    required String titular,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final d = numero.replaceAll(RegExp(r'\D'), '');
    if (!Validadores.luhn(d)) throw const ErrorApp('El número de tarjeta no es válido.');
    final hoy = DateTime.now();
    if (DateTime(anio, mes + 1).isBefore(DateTime(hoy.year, hoy.month))) {
      throw const ErrorApp('La tarjeta está vencida.');
    }
    if (!RegExp(r'^\d{3,4}$').hasMatch(cvv)) throw const ErrorApp('CVV inválido.');
    return TarjetaTokenizada(
      token: 'tok_sbx_${d.substring(d.length - 4)}_${_azar.nextInt(1 << 32)}',
      marca: Validadores.marcaTarjeta(d),
      ultimos4: d.substring(d.length - 4),
    );
  }

  @override
  Future<ResultadoCobro> cobrar({
    required String token,
    required double monto,
    required String claveIdempotencia,
    required String folio,
  }) async {
    final previo = _vistos[claveIdempotencia];
    if (previo != null) return previo; // misma clave = misma respuesta
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    final rechazada = token.contains('_0002_');
    final r = ResultadoCobro(
      aprobado: !rechazada,
      referencia: 'SBX-${DateTime.now().millisecondsSinceEpoch}',
      motivo: rechazada ? 'El banco rechazó la tarjeta.' : null,
    );
    _vistos[claveIdempotencia] = r;
    return r;
  }

  @override
  Future<ResultadoCobro> transferir({
    required double monto,
    required String clabe,
    required String beneficiario,
    required String concepto,
    required String claveIdempotencia,
  }) async {
    final previo = _vistos[claveIdempotencia];
    if (previo != null) return previo;
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    final r = ResultadoCobro(aprobado: true, referencia: 'SPEI-SBX-${100000 + _azar.nextInt(899999)}');
    _vistos[claveIdempotencia] = r;
    return r;
  }
}

/// Producción: la app llama por HTTPS a una Edge Function de Supabase, que es la
/// única que conoce la llave secreta de la pasarela. Ver supabase/functions/.
class PasarelaEdgeFunction implements PasarelaPagos {
  PasarelaEdgeFunction(this._db);
  final SupabaseClient _db;

  Future<Map<String, dynamic>> _llamar(String accion, Map<String, dynamic> datos) async {
    final r = await _db.functions
        .invoke('procesar-pago', body: {'accion': accion, ...datos})
        .timeout(PagosConfig.tiempoLimite);
    final data = r.data;
    final mapa = data is String ? jsonDecode(data) as Map<String, dynamic> : data as Map<String, dynamic>;
    if (mapa['error'] != null) throw ErrorApp(mapa['error'] as String);
    return mapa;
  }

  @override
  Future<TarjetaTokenizada> tokenizar({
    required String numero,
    required int mes,
    required int anio,
    required String cvv,
    required String titular,
  }) async {
    // En producción, lo correcto es tokenizar con el SDK oficial de la pasarela
    // (los datos de la tarjeta van directo a ella, nunca a tu servidor).
    throw const ErrorApp('Configura el SDK de tu pasarela para tokenizar tarjetas.');
  }

  @override
  Future<ResultadoCobro> cobrar({
    required String token,
    required double monto,
    required String claveIdempotencia,
    required String folio,
  }) async {
    final m = await _llamar('cobrar', {
      'token': token,
      'monto': monto,
      'clave_idempotencia': claveIdempotencia,
      'folio': folio,
    });
    return ResultadoCobro(
      aprobado: m['aprobado'] == true,
      referencia: m['referencia'] as String? ?? '',
      motivo: m['motivo'] as String?,
    );
  }

  @override
  Future<ResultadoCobro> transferir({
    required double monto,
    required String clabe,
    required String beneficiario,
    required String concepto,
    required String claveIdempotencia,
  }) async {
    final m = await _llamar('transferir', {
      'monto': monto,
      'clabe': clabe,
      'beneficiario': beneficiario,
      'concepto': concepto,
      'clave_idempotencia': claveIdempotencia,
    });
    return ResultadoCobro(
      aprobado: m['aprobado'] == true,
      referencia: m['referencia'] as String? ?? '',
      motivo: m['motivo'] as String?,
    );
  }
}
