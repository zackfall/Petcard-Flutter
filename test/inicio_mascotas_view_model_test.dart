import 'package:flutter_test/flutter_test.dart';
import 'package:petcard/features/inicio/presentation/inicio_view_model.dart';
import 'package:petcard/features/mascotas/data/mascotas_repository_impl.dart';
import 'package:petcard/features/mascotas/domain/evento.dart';
import 'package:petcard/features/mascotas/domain/mascota.dart';
import 'package:petcard/features/mascotas/presentation/mascotas_view_model.dart';
import 'package:petcard/shared/fechas.dart';

void main() {
  Mascota mascota(String nombre) => Mascota(
        nombre: nombre,
        especie: 'Perro',
        raza: 'Criollo',
        fechaNacimiento: DateTime(2023, 1, 1),
      );

  group('InicioViewModel', () {
    test('próximos ordenados con día/hora y nombre de mascota; máx 3',
        () async {
      final repo = MascotasRepositoryImpl();
      final id = await repo.guardarMascota(mascota('Max'));
      final hoy = hoyInicio();
      for (var i = 4; i >= 1; i--) {
        await repo.guardarEvento(Evento(
          mascotaId: id,
          tipo: TipoEvento.vacuna,
          titulo: 'Evento $i',
          fecha: hoy.add(Duration(days: i)),
        ));
      }
      await repo.guardarEvento(Evento(
        mascotaId: id,
        tipo: TipoEvento.controlVeterinario,
        titulo: 'Hoy con hora',
        fecha: hoy,
        horaMinutos: 600,
      ));
      final vm = InicioViewModel(repositorio: repo);
      addTearDown(vm.dispose);

      expect(vm.estado.cargando, isFalse);
      expect(vm.estado.proximos.length, 3);
      expect(vm.estado.proximos.first.titulo, 'Hoy con hora • Hoy, 10:00 AM');
      expect(vm.estado.proximos.first.mascota, 'Max');
      expect(vm.estado.proximos[1].titulo,
          'Evento 1 • Mañana');
      expect(vm.estado.proximos[2].titulo,
          'Evento 2 • ${formatearFecha(hoy.add(const Duration(days: 2)))}');
    });

    test('historial: solo hechos, más nuevo primero, máx 5; reacciona al repo',
        () async {
      final repo = MascotasRepositoryImpl();
      final id = await repo.guardarMascota(mascota('Max'));
      final hoy = hoyInicio();
      for (var i = 6; i >= 1; i--) {
        await repo.guardarEvento(Evento(
          mascotaId: id,
          tipo: TipoEvento.bano,
          titulo: 'Baño $i',
          fecha: hoy.subtract(Duration(days: i)),
          hecho: true,
        ));
      }
      final pendienteId = await repo.guardarEvento(Evento(
        mascotaId: id,
        tipo: TipoEvento.vacuna,
        titulo: 'Vacuna',
        fecha: hoy.add(const Duration(days: 1)),
      ));
      final vm = InicioViewModel(repositorio: repo);
      addTearDown(vm.dispose);

      expect(vm.estado.historial.length, 5);
      expect(vm.estado.historial.first.titulo, 'Baño 1');
      expect(vm.estado.historial.first.fechaTexto,
          formatearFecha(hoy.subtract(const Duration(days: 1))));
      expect(vm.estado.historial.map((e) => e.titulo), isNot(contains('Vacuna')));

      // Marcar hecho entra al historial solo, vía el repositorio reactivo.
      await repo.marcarEventoHecho(pendienteId);
      expect(vm.estado.proximos, isEmpty);
      expect(vm.estado.historial.first.titulo, 'Vacuna');
    });
  });

  group('MascotasViewModel', () {
    test('próximo seguimiento: Hoy / Mañana / d/m / sin seguimientos',
        () async {
      final repo = MascotasRepositoryImpl();
      final hoy = hoyInicio();
      final conHoy = await repo.guardarMascota(mascota('Max'));
      final conManana = await repo.guardarMascota(mascota('Luna'));
      final conFecha = await repo.guardarMascota(mascota('Bobby'));
      await repo.guardarMascota(mascota('Rex'));
      await repo.guardarEvento(Evento(
        mascotaId: conHoy,
        tipo: TipoEvento.vacuna,
        titulo: 'Vacuna',
        fecha: hoy,
      ));
      await repo.guardarEvento(Evento(
        mascotaId: conManana,
        tipo: TipoEvento.vacuna,
        titulo: 'Vacuna',
        fecha: hoy.add(const Duration(days: 1)),
      ));
      final lejana = hoy.add(const Duration(days: 10));
      await repo.guardarEvento(Evento(
        mascotaId: conFecha,
        tipo: TipoEvento.vacuna,
        titulo: 'Vacuna',
        fecha: lejana,
      ));
      final vm = MascotasViewModel(repositorio: repo);
      addTearDown(vm.dispose);

      expect(vm.estado.cargando, isFalse);
      expect(vm.estado.mascotas.length, 4);
      expect(vm.estado.mascotas[0].proximo, 'Próx. Seguimiento: Hoy');
      expect(vm.estado.mascotas[1].proximo, 'Próx. Seguimiento: Mañana');
      expect(vm.estado.mascotas[2].proximo,
          'Próx. Seguimiento: ${lejana.day}/${lejana.month}');
      expect(vm.estado.mascotas[3].proximo, 'Sin seguimientos');
    });

    test('onEliminar borra la mascota y la lista se actualiza sola', () async {
      final repo = MascotasRepositoryImpl();
      final id = await repo.guardarMascota(mascota('Max'));
      final vm = MascotasViewModel(repositorio: repo);
      addTearDown(vm.dispose);

      expect(vm.estado.mascotas.single.nombre, 'Max');
      await vm.onEliminar(id);
      expect(vm.estado.mascotas, isEmpty);
      expect(repo.mascotas, isEmpty);
    });
  });
}