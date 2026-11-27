/// Configuración de la pasarela de pagos.
///
/// Hoy la app usa el MODO SANDBOX (no se cobra dinero real). Cuando tengas las
/// credenciales de producción (Stripe, Mercado Pago, Conekta, Openpay...):
///   1. Despliega la Edge Function `supabase/functions/procesar-pago` con la llave
///      SECRETA de la pasarela como secreto de Supabase (nunca en la app).
///   2. Compila con --dart-define=PAGOS_MODO=produccion
/// La app solo envía un token de tarjeta y la clave de idempotencia por HTTPS.
class PagosConfig {
  PagosConfig._();

  static const String modo = String.fromEnvironment('PAGOS_MODO', defaultValue: 'sandbox');

  static bool get esSandbox => modo != 'produccion';

  /// Reintentos ante errores de red (con espera exponencial: 1 s, 2 s, 4 s).
  static const int maxReintentos = 3;

  /// Tiempo máximo de espera de cada llamada a la pasarela.
  static const Duration tiempoLimite = Duration(seconds: 20);
}
