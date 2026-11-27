import 'package:aquageo/core/formato.dart';
import 'package:aquageo/core/validadores.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validadores', () {
    test('contrato de 5 a 10 dígitos', () {
      expect(Validadores.contrato('10432'), isNull);
      expect(Validadores.contrato('1234'), isNotNull);
      expect(Validadores.contrato('12345678901'), isNotNull);
      expect(Validadores.contrato('12a45'), isNotNull);
    });

    test('Luhn de tarjetas de prueba', () {
      expect(Validadores.luhn('4242 4242 4242 4242'), isTrue);
      expect(Validadores.luhn('4242 4242 4242 4241'), isFalse);
      expect(Validadores.marcaTarjeta('5555555555554444'), 'Mastercard');
    });

    test('CLABE con dígito verificador', () {
      expect(Validadores.clabe('002010077777777771'), isTrue);
      expect(Validadores.clabe('002010077777777772'), isFalse);
      expect(Validadores.clabe('12345'), isFalse);
    });

    test('contraseña segura', () {
      expect(Validadores.password('agua1234'), isNull);
      expect(Validadores.password('corta1'), isNotNull);
      expect(Validadores.password('sololetras'), isNotNull);
    });

    test('monto con límite', () {
      expect(Validadores.monto('250.50'), isNull);
      expect(Validadores.monto('0'), isNotNull);
      expect(Validadores.monto('60000'), isNotNull);
    });
  });

  group('Formato', () {
    test('moneda', () {
      expect(Formato.moneda(1234.5), r'$1,234.50');
      expect(Formato.moneda(0), r'$0.00');
    });
    test('relativo', () {
      final ahora = DateTime(2026, 11, 26, 12);
      expect(Formato.relativo(ahora.subtract(const Duration(minutes: 5)), ahora: ahora), 'hace 5 min');
      expect(Formato.relativo(ahora.subtract(const Duration(hours: 3)), ahora: ahora), 'hace 3 h');
    });
  });
}
