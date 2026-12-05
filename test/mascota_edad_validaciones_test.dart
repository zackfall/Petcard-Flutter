import 'package:flutter_test/flutter_test.dart';
import 'package:petcard/features/mascotas/domain/mascota.dart';
import 'package:petcard/features/mascotas/presentation/agregar_mascota_view_model.dart';
import 'package:petcard/features/mascotas/presentation/validaciones_mascota.dart';
import 'package:petcard/shared/fechas.dart';

import 'mascotas_repository_impl.dart';

void main() {
  group('formatAge', () {
    test('menos de 12 meses usa singular/plural correcto', () {
      expect(formatAge(0), '0 meses');
      expect(formatAge(1), '1 mes');
      expect(formatAge(2), '2 meses');
      expect(formatAge(11), '11 meses');
    });

    test('años exactos', () {
      expect(formatAge(12), '1 año');
      expect(formatAge(24), '2 años');
      expect(formatAge(36), '3 años');
    });

    test('años y meses con singular/plural correcto', () {
      expect(formatAge(13), '1 año y 1 mes');
      expect(formatAge(14), '1 año y 2 meses');
      expect(formatAge(23), '1 año y 11 meses');
      expect(formatAge(25), '2 años y 1 mes');
      expect(formatAge(26), '2 años y 2 meses');
    });

    test('el perfil usa formatAge en lineaPerfil', () {
      const mascota = Mascota(
        nombre: 'Max',
        especie: 'Perro',
        raza: 'Criollo',
        ageMonths: 14,
      );

      expect(mascota.lineaPerfil, 'Criollo • 1 año y 2 meses');
    });
  });

  group('validaciones del formulario', () {
    test('nombre obligatorio y sin espacios vacíos', () {
      expect(validarNombre(null), 'El nombre es obligatorio.');
      expect(validarNombre('   '), 'El nombre es obligatorio.');
      expect(validarNombre('  Max  '), isNull);
    });

    test('especie obligatoria', () {
      expect(validarEspecie(null), 'La especie es obligatoria.');
      expect(validarEspecie('  '), 'La especie es obligatoria.');
      expect(validarEspecie('Perro'), isNull);
    });

    test('años: entero no negativo o vacío', () {
      expect(validarAnios(''), isNull);
      expect(validarAnios('0'), isNull);
      expect(validarAnios('3'), isNull);
      expect(validarAnios('abc'), 'Los años deben ser un número entero.');
      expect(validarAnios('-1'), 'Los años no pueden ser negativos.');
    });

    test('meses: entero entre 0 y 11', () {
      expect(validarMeses(''), isNull);
      expect(validarMeses('0'), isNull);
      expect(validarMeses('11'), isNull);
      expect(validarMeses('12'), 'Los meses deben estar entre 0 y 11.');
      expect(validarMeses('-1'), 'Los meses deben estar entre 0 y 11.');
      expect(validarMeses('abc'), 'Los meses deben ser un número entero.');
    });

    test('la edad total debe ser al menos 1 mes', () {
      expect(edadTotalMeses('0', '0'), isNull);
      expect(validarEdadTotal('0', '0'), 'La edad debe ser al menos 1 mes.');
      expect(edadTotalMeses('0', '1'), 1);
      expect(edadTotalMeses('1', '0'), 12);
      expect(edadTotalMeses('2', '3'), 27);
      expect(validarEdadTotal('0', '1'), isNull);
    });

    test('peso obligatorio, numérico y mayor que 0 (punto o coma)', () {
      expect(validarPeso(''), 'El peso es obligatorio.');
      expect(validarPeso('0'), 'El peso debe ser mayor que 0.');
      expect(validarPeso('-1'), 'El peso debe ser mayor que 0.');
      expect(validarPeso('abc'), 'Ingresa un peso válido (ej. 4.5).');
      expect(validarPeso('4.5'), isNull);
      expect(validarPeso('4,5'), isNull);
    });
  });

  group('AgregarMascotaViewModel', () {
    test('solo guarda con nombre, edad >= 1 mes y peso > 0', () async {
      final repo = MascotasRepositoryImpl();
      final vm = AgregarMascotaViewModel(repositorio: repo);
      addTearDown(vm.dispose);

      expect(vm.estado.puedeGuardar, isFalse);

      vm.onNombreChange('Max');
      vm.onEspecieChange('Perro');
      vm.onAniosChange('0');
      vm.onMesesChange('0');
      vm.onPesoChange('4');
      expect(vm.estado.puedeGuardar, isFalse, reason: 'edad total 0');

      vm.onMesesChange('1');
      expect(vm.estado.puedeGuardar, isTrue);

      vm.onPesoChange('0');
      expect(vm.estado.puedeGuardar, isFalse, reason: 'peso 0');

      vm.onPesoChange('4,5');
      expect(vm.estado.puedeGuardar, isTrue);
      expect(await vm.onGuardar(), isTrue);

      expect(repo.mascotas.single.ageMonths, 1);
      expect(repo.mascotas.single.pesoKg, 4.5);
    });

    test('precarga los datos y actualiza la mascota en modo edición', () async {
      final repo = MascotasRepositoryImpl();
      final id = await repo.guardarMascota(
        const Mascota(
          nombre: 'Max',
          especie: 'Perro',
          raza: 'Criollo',
          ageMonths: 26,
          pesoKg: 4.5,
        ),
      );
      final vm = AgregarMascotaViewModel(
        repositorio: repo,
        mascota: repo.mascotaPorId(id)!,
      );
      addTearDown(vm.dispose);

      expect(vm.estado.esEdicion, isTrue);
      expect(vm.estado.edadAnios, '2');
      expect(vm.estado.edadMeses, '2');

      vm.onNombreChange('Max II');
      vm.onAniosChange('3');
      vm.onMesesChange('1');
      vm.onPesoChange('5,25');
      expect(await vm.onGuardar(), isTrue);

      final actualizada = repo.mascotaPorId(id)!;
      expect(actualizada.nombre, 'Max II');
      expect(actualizada.ageMonths, 37);
      expect(actualizada.pesoKg, 5.25);
    });
  });
}
