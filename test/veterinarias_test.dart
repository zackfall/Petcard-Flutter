import 'package:flutter_test/flutter_test.dart';
import 'package:petcard/features/eventos/presentation/eventos_pendientes_view_model.dart';
import 'package:petcard/features/mascotas/presentation/mascotas_view_model.dart';
import 'package:petcard/features/veterinarias/presentation/veterinarias_view_model.dart';

import 'mascotas_repository_impl.dart';
import 'veterinarias_repository_impl.dart';

void main() {
  group('VeterinariasViewModel', () {
    test('guardar valida el nombre obligatorio (regla en el ViewModel)',
        () async {
      final repo = VeterinariasRepositoryImpl();
      final vm = VeterinariasViewModel(repositorio: repo);

      expect(vm.estado.veterinarias, isEmpty);

      final error = await vm.onGuardar(nombre: '   ');
      expect(error, 'El nombre es obligatorio.');
      expect(repo.veterinarias, isEmpty, reason: 'no guarda si es inválido');
    });

    test('guardar recorta textos y eliminar quita de la lista', () async {
      final repo = VeterinariasRepositoryImpl();
      final vm = VeterinariasViewModel(repositorio: repo);

      final error = await vm.onGuardar(
        nombre: '  Clínica Central  ',
        telefono: ' 099 ',
        direccion: '   ',
      );
      expect(error, isNull);
      expect(vm.estado.veterinarias, hasLength(1));
      expect(vm.estado.veterinarias.single.nombre, 'Clínica Central');
      expect(vm.estado.veterinarias.single.telefono, '099');
      expect(vm.estado.veterinarias.single.direccion, isNull);

      await vm.onEliminar(vm.estado.veterinarias.single.id);
      expect(vm.estado.veterinarias, isEmpty);
    });

    test('estado de error y reintento tras un fallo de red', () async {
      final repo = VeterinariasRepositoryImpl()..fallarCargar = true;
      final vm = VeterinariasViewModel(repositorio: repo);

      await vm.onReintentar();
      expect(vm.estado.error, contains('Sin conexión'));
      expect(vm.estado.cargando, isFalse);

      repo.fallarCargar = false;
      await vm.onReintentar();
      expect(vm.estado.error, isNull);
    });
  });

  group('estado de error de carga en las listas', () {
    test('MascotasViewModel expone el error y reintenta', () async {
      final repo = MascotasRepositoryImpl()..fallarCargar = true;
      final vm = MascotasViewModel(repositorio: repo);
      expect(vm.estado.error, isNull);

      await vm.onReintentar();
      expect(vm.estado.error, contains('Sin conexión'));

      repo.fallarCargar = false;
      await vm.onReintentar();
      expect(vm.estado.error, isNull);
      expect(vm.estado.cargando, isFalse);
    });

    test('EventosPendientesViewModel expone el error y reintenta', () async {
      final repo = MascotasRepositoryImpl()..fallarCargar = true;
      final vm = EventosPendientesViewModel(repositorio: repo);
      expect(vm.estado.error, isNull);

      await vm.onReintentar();
      expect(vm.estado.error, contains('Sin conexión'));

      repo.fallarCargar = false;
      await vm.onReintentar();
      expect(vm.estado.error, isNull);
    });
  });
}
