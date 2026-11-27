import '_json.dart';

class Factura {
  const Factura({
    required this.id,
    required this.periodo,
    required this.consumoM3,
    required this.monto,
    required this.vence,
    required this.pagada,
    required this.creadoEn,
  });

  final String id;
  final String periodo;
  final double consumoM3;
  final double monto;
  final DateTime vence;
  final bool pagada;
  final DateTime creadoEn;

  bool get vencida => !pagada && vence.isBefore(DateTime.now());

  factory Factura.desdeMapa(Map<String, dynamic> m) => Factura(
        id: m['id'] as String,
        periodo: m['periodo'] as String,
        consumoM3: aDouble(m['consumo_m3']),
        monto: aDouble(m['monto']),
        vence: DateTime.parse(m['vence'] as String),
        pagada: m['pagada'] as bool,
        creadoEn: aFecha(m['creado_en']),
      );
}

class MetodoPago {
  const MetodoPago({required this.id, required this.marca, required this.ultimos4, this.token});

  final String id;
  final String marca;
  final String ultimos4;
  final String? token;

  String get descripcion => '$marca •••• $ultimos4';

  factory MetodoPago.desdeMapa(Map<String, dynamic> m) => MetodoPago(
        id: m['id'] as String,
        marca: m['marca'] as String,
        ultimos4: m['ultimos4'] as String,
        token: m['token_pasarela'] as String?,
      );
}

enum EstadoPago { pendiente, procesando, confirmado, fallido }

extension EstadoPagoX on EstadoPago {
  String get etiqueta => switch (this) {
        EstadoPago.pendiente => 'Por verificar',
        EstadoPago.procesando => 'Procesando',
        EstadoPago.confirmado => 'Confirmado',
        EstadoPago.fallido => 'Fallido',
      };
}

class Pago {
  const Pago({
    required this.id,
    required this.usuarioId,
    required this.folio,
    required this.monto,
    required this.metodo,
    required this.descripcionMetodo,
    required this.estado,
    required this.claveIdempotencia,
    required this.creadoEn,
    this.referencia,
    this.error,
    this.confirmadoEn,
    this.contrato,
    this.familia,
    this.comprobanteRuta,
    this.referenciaCliente,
  });

  final String id;
  final String usuarioId;
  final String folio;
  final double monto;
  final String metodo;
  final String descripcionMetodo;
  final EstadoPago estado;
  final String claveIdempotencia;
  final DateTime creadoEn;
  final String? referencia;
  final String? error;
  final DateTime? confirmadoEn;
  final String? contrato;
  final String? familia;
  final String? comprobanteRuta;
  final String? referenciaCliente;

  bool get esTransferencia => metodo == 'transferencia';

  factory Pago.desdeMapa(Map<String, dynamic> m) {
    final perfil = m['perfiles'] as Map<String, dynamic>?;
    return Pago(
      id: m['id'] as String,
      usuarioId: m['usuario_id'] as String,
      folio: m['folio'] as String,
      monto: aDouble(m['monto']),
      metodo: m['metodo'] as String,
      descripcionMetodo: m['descripcion_metodo'] as String,
      estado: EstadoPago.values.byName(m['estado'] as String),
      claveIdempotencia: m['clave_idempotencia'] as String,
      creadoEn: aFecha(m['creado_en']),
      referencia: m['referencia_pasarela'] as String?,
      error: m['error'] as String?,
      confirmadoEn: aFechaONula(m['confirmado_en']),
      contrato: perfil?['contrato'] as String?,
      familia: perfil?['familia'] as String?,
      comprobanteRuta: m['comprobante_ruta'] as String?,
      referenciaCliente: m['referencia_cliente'] as String?,
    );
  }
}

/// Cuenta bancaria donde el organismo recibe los pagos por transferencia.
class ConfigPago {
  const ConfigPago({required this.banco, required this.beneficiario, required this.clabe});
  final String banco;
  final String beneficiario;
  final String clabe;

  factory ConfigPago.desdeMapa(Map<String, dynamic> m) => ConfigPago(
        banco: m['banco'] as String,
        beneficiario: m['beneficiario'] as String,
        clabe: m['clabe'] as String,
      );
}

enum EstadoTransferencia { pendiente, procesando, completada, fallida }

extension EstadoTransferenciaX on EstadoTransferencia {
  String get etiqueta => switch (this) {
        EstadoTransferencia.pendiente => 'Pendiente',
        EstadoTransferencia.procesando => 'Procesando',
        EstadoTransferencia.completada => 'Completada',
        EstadoTransferencia.fallida => 'Fallida',
      };
}

class Transferencia {
  const Transferencia({
    required this.id,
    required this.folio,
    required this.monto,
    required this.clabeDestino,
    required this.beneficiario,
    required this.concepto,
    required this.estado,
    required this.creadoEn,
    required this.actualizadoEn,
    this.referencia,
    this.sello,
    this.error,
  });

  final String id;
  final String folio;
  final double monto;
  final String clabeDestino;
  final String beneficiario;
  final String concepto;
  final EstadoTransferencia estado;
  final DateTime creadoEn;
  final DateTime actualizadoEn;
  final String? referencia;
  final String? sello;
  final String? error;

  factory Transferencia.desdeMapa(Map<String, dynamic> m) => Transferencia(
        id: m['id'] as String,
        folio: m['folio'] as String,
        monto: aDouble(m['monto']),
        clabeDestino: m['clabe_destino'] as String,
        beneficiario: m['beneficiario'] as String,
        concepto: m['concepto'] as String,
        estado: EstadoTransferencia.values.byName(m['estado'] as String),
        creadoEn: aFecha(m['creado_en']),
        actualizadoEn: aFecha(m['actualizado_en']),
        referencia: m['referencia'] as String?,
        sello: m['sello'] as String?,
        error: m['error'] as String?,
      );
}
