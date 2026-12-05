import 'package:flutter_test/flutter_test.dart';
import 'package:petcard/features/auth/presentation/validaciones_auth.dart';

void main() {
  group('validarEmail', () {
    test('rechaza vacío', () {
      expect(validarEmail(''), 'Ingresa tu email.');
      expect(validarEmail(null), 'Ingresa tu email.');
    });

    test('rechaza formatos inválidos', () {
      expect(validarEmail('petcard.app'), 'Ingresa un email válido.');
      expect(validarEmail('a@b'), 'Ingresa un email válido.');
      expect(validarEmail('a b@petcard.app'), 'Ingresa un email válido.');
    });

    test('acepta un email válido y recorta espacios', () {
      expect(validarEmail('alguien@petcard.app'), isNull);
      expect(validarEmail('  alguien@petcard.app  '), isNull);
    });
  });

  group('validarPassword', () {
    test('rechaza vacío', () {
      expect(validarPassword(''), 'Ingresa tu contraseña.');
      expect(validarPassword(null), 'Ingresa tu contraseña.');
    });

    test('rechaza menos de 6 caracteres', () {
      expect(
        validarPassword('12345'),
        'La contraseña debe tener al menos 6 caracteres.',
      );
    });

    test('acepta 6 o más caracteres', () {
      expect(validarPassword('123456'), isNull);
      expect(validarPassword('secreta'), isNull);
    });
  });

  group('validarConfirmacion', () {
    test('rechaza vacío', () {
      expect(validarConfirmacion('', 'secreta'), 'Repite la contraseña.');
    });

    test('rechaza distinta', () {
      expect(
        validarConfirmacion('otra', 'secreta'),
        'Las contraseñas no coinciden.',
      );
    });

    test('acepta igual', () {
      expect(validarConfirmacion('secreta', 'secreta'), isNull);
    });
  });

  group('validarNombreCuenta', () {
    test('rechaza vacío o solo espacios', () {
      expect(validarNombreCuenta(''), 'Ingresa tu nombre.');
      expect(validarNombreCuenta('   '), 'Ingresa tu nombre.');
    });

    test('acepta un nombre', () {
      expect(validarNombreCuenta('Rion'), isNull);
    });
  });
}
