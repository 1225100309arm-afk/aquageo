import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// App de banco que el cliente puede abrir para hacer su transferencia.
class AppBanco {
  const AppBanco(this.nombre, this.sigla, this.paquete, this.color);
  final String nombre;
  final String sigla; // texto corto dentro del círculo
  final String paquete; // nombre del paquete en Android
  final int color;
}

/// Abre la app del banco del cliente. Si no la tiene instalada, abre la Play Store.
///
/// Los bancos no dan "tokens" para cobrar desde otra app: el cliente paga
/// dentro de su propia app de banco y luego sube su comprobante en AquaGeo.
class AppsBanco {
  AppsBanco._();

  static const List<AppBanco> lista = [
    AppBanco('BBVA', 'BBVA', 'com.bancomer.mbanking', 0xFF004481),
    AppBanco('Nu', 'nu', 'com.nu.production', 0xFF820AD1),
    AppBanco('Mercado Pago', 'MP', 'com.mercadopago.wallet', 0xFF009EE3),
    AppBanco('Santander', 'S', 'mx.bancosantander.supermovil', 0xFFEC0000),
    AppBanco('Banamex', 'B', 'com.citibanamex.banamexmobile', 0xFF1E3A8A),
    AppBanco('Banorte', 'BN', 'com.banorte.movil', 0xFFEB0029),
    AppBanco('Banco Azteca', 'BA', 'com.bancoazteca.bazdigitalmovil', 0xFF00A650),
    AppBanco('BanCoppel', 'BC', 'com.bancoppel.bancoppelmovil', 0xFFF2B705),
  ];

  /// Devuelve true si se abrió la app del banco, false si se mandó a la tienda.
  static Future<bool> abrir(AppBanco banco) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final intento = AndroidIntent(
        action: 'action_main',
        category: 'android.intent.category.LAUNCHER',
        package: banco.paquete,
      );
      try {
        if (await intento.canResolveActivity() ?? false) {
          await intento.launch();
          return true;
        }
      } catch (_) {
        // Si falla, seguimos a la tienda.
      }
      final tienda = Uri.parse('market://details?id=${banco.paquete}');
      if (!await launchUrl(tienda, mode: LaunchMode.externalApplication)) {
        await launchUrl(Uri.parse('https://play.google.com/store/apps/details?id=${banco.paquete}'),
            mode: LaunchMode.externalApplication);
      }
      return false;
    }
    final busqueda = Uri.parse('https://www.google.com/search?q=${Uri.encodeComponent('app ${banco.nombre} México')}');
    await launchUrl(busqueda, mode: LaunchMode.externalApplication);
    return false;
  }
}
