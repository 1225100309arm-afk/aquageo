/// Validaciones de formularios. Devuelven null si el valor es válido.
class Validadores {
  Validadores._();

  static String? contrato(String? v) {
    final t = (v ?? '').trim();
    if (!RegExp(r'^\d{5,10}$').hasMatch(t)) return 'De 5 a 10 dígitos';
    return null;
  }

  static String? password(String? v) {
    final t = v ?? '';
    if (t.length < 8) return 'Mínimo 8 caracteres';
    if (!RegExp(r'[A-Za-z]').hasMatch(t) || !RegExp(r'\d').hasMatch(t)) {
      return 'Combina letras y números';
    }
    return null;
  }

  static String? requerido(String? v, {int min = 3, String campo = 'Este campo'}) {
    final t = (v ?? '').trim();
    if (t.length < min) return '$campo es obligatorio';
    return null;
  }

  static String? pin(String? v) =>
      RegExp(r'^\d{4}$').hasMatch(v ?? '') ? null : 'El PIN tiene 4 dígitos';

  static String? telefono(String? v) {
    final t = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (t.isEmpty) return null;
    return RegExp(r'^\d{10}$').hasMatch(t) ? null : 'Teléfono de 10 dígitos';
  }

  /// Algoritmo de Luhn para números de tarjeta.
  static bool luhn(String numero) {
    final d = numero.replaceAll(RegExp(r'\D'), '');
    if (d.length < 13 || d.length > 19) return false;
    var suma = 0;
    var doble = false;
    for (var i = d.length - 1; i >= 0; i--) {
      var n = int.parse(d[i]);
      if (doble) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      suma += n;
      doble = !doble;
    }
    return suma % 10 == 0;
  }

  static String marcaTarjeta(String numero) {
    final d = numero.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('4')) return 'Visa';
    if (RegExp(r'^(5[1-5]|2[2-7])').hasMatch(d)) return 'Mastercard';
    if (RegExp(r'^3[47]').hasMatch(d)) return 'American Express';
    return 'Tarjeta';
  }

  /// CLABE interbancaria: 18 dígitos con dígito verificador (Banxico).
  static bool clabe(String c) {
    if (!RegExp(r'^\d{18}$').hasMatch(c)) return false;
    const pesos = [3, 7, 1];
    var suma = 0;
    for (var i = 0; i < 17; i++) {
      suma += (int.parse(c[i]) * pesos[i % 3]) % 10;
    }
    return (10 - suma % 10) % 10 == int.parse(c[17]);
  }

  static String? monto(String? v, {double maximo = 50000}) {
    final n = double.tryParse((v ?? '').replaceAll(',', '').trim());
    if (n == null || n <= 0) return 'Escribe un monto válido';
    if (n > maximo) return 'Máximo \$${maximo.toStringAsFixed(0)}';
    return null;
  }
}
