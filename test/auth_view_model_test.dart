import 'package:flutter_test/flutter_test.dart';
import 'package:petcard/features/auth/presentation/ingreso_view_model.dart';
import 'package:petcard/features/auth/presentation/registro_view_model.dart';

import 'auth_falso.dart';

void main() {
  group('IngresoViewModel', () {
    test('acumula email/password y solo habilita el botón con ambos', () {
      final vm = IngresoViewModel(auth: AuthRepositoryFalso());
      addTearDown(vm.dispose);

      expect(vm.estado.puedeEntrar, isFalse);
      vm.onEmailChange('alguien@petcard.app');
      expect(vm.estado.puedeEntrar, isFalse);
      vm.onPasswordChange('secreta');
      expect(vm.estado.puedeEntrar, isTrue);
      expect(vm.estado.enviando, isFalse);
      expect(vm.estado.error, isNull);
    });

    test(
      'error del repositorio queda en el estado y no inicia sesión',
      () async {
        final auth = AuthRepositoryFalso(autenticado: false);
        final vm = IngresoViewModel(auth: auth);
        addTearDown(vm.dispose);

        vm.onEmailChange('alguien@petcard.app');
        vm.onPasswordChange('mala12');
        await vm.onEntrar();

        expect(vm.estado.error, 'Email o contraseña incorrectos.');
        expect(vm.estado.enviando, isFalse);
        expect(auth.autenticado, isFalse);
      },
    );

    test('credenciales válidas inician sesión y limpian el estado', () async {
      final auth = AuthRepositoryFalso(autenticado: false);
      final vm = IngresoViewModel(auth: auth);
      addTearDown(vm.dispose);

      vm.onEmailChange('alguien@petcard.app');
      vm.onPasswordChange('secreta');
      await vm.onEntrar();

      expect(vm.estado.error, isNull);
      expect(vm.estado.email, isEmpty);
      expect(auth.autenticado, isTrue);
      expect(auth.sesion?.email, 'alguien@petcard.app');
    });

    test('escribir de nuevo borra el error mostrado', () async {
      final vm = IngresoViewModel(
        auth: AuthRepositoryFalso(autenticado: false),
      );
      addTearDown(vm.dispose);

      vm.onEmailChange('alguien@petcard.app');
      vm.onPasswordChange('mala12');
      await vm.onEntrar();
      expect(vm.estado.error, isNotNull);

      vm.onPasswordChange('secreta');
      expect(vm.estado.error, isNull);
    });
  });

  group('RegistroViewModel', () {
    test('contraseñas distintas: error y no registra', () async {
      final auth = AuthRepositoryFalso(autenticado: false);
      final vm = RegistroViewModel(auth: auth);
      addTearDown(vm.dispose);

      vm.onNombreChange('Rion');
      vm.onEmailChange('rion@petcard.app');
      vm.onPasswordChange('secreta');
      vm.onConfirmacionChange('otra');
      await vm.onRegistrar();

      expect(vm.estado.error, 'Las contraseñas no coinciden.');
      expect(vm.estado.enviando, isFalse);
      expect(auth.autenticado, isFalse);
    });

    test('registro válido: sesión iniciada y estado limpio', () async {
      final auth = AuthRepositoryFalso(autenticado: false);
      final vm = RegistroViewModel(auth: auth);
      addTearDown(vm.dispose);

      vm.onNombreChange('Rion');
      vm.onEmailChange('rion@petcard.app');
      vm.onPasswordChange('secreta');
      vm.onConfirmacionChange('secreta');
      expect(vm.estado.puedeRegistrar, isTrue);
      await vm.onRegistrar();

      expect(vm.estado.error, isNull);
      expect(vm.estado.nombre, isEmpty);
      expect(auth.autenticado, isTrue);
      expect(auth.sesion?.nombre, 'Rion');
    });

    test('el registro solo se intenta con los 4 campos', () {
      final vm = RegistroViewModel(auth: AuthRepositoryFalso());
      addTearDown(vm.dispose);

      vm.onNombreChange('Rion');
      vm.onEmailChange('rion@petcard.app');
      vm.onPasswordChange('secreta');
      expect(vm.estado.puedeRegistrar, isFalse);
      vm.onConfirmacionChange('secreta');
      expect(vm.estado.puedeRegistrar, isTrue);
    });
  });
}
