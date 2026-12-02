import 'package:flutter/foundation.dart';

import '../domain/evento.dart';
import '../domain/mascota.dart';

/// Contrato del repositorio de mascotas y eventos.
///
/// Los ViewModels dependen SOLO de esta clase. La implementación de la app es
/// `MascotasRepositorySupabase` (datos en el backend, sin persistencia local
/// de negocio); en las pruebas se usa un doble en memoria.
abstract class MascotasRepository extends ChangeNotifier {
  List<Mascota> get mascotas;

  Mascota? mascotaPorId(int id);

  List<Evento> eventosDeMascota(int mascotaId);

  List<Evento> get eventos;

  /// Eventos no realizados, ordenados por fecha ascendente
  /// (pantalla "Eventos pendientes", igual que `observarPendientes`).
  List<Evento> get pendientes;

  Evento? eventoPorId(int id);

  /// Descarga los datos del usuario y los deja disponibles en memoria (los
  /// getters son síncronos). Sin sesión vigente, limpia lo que haya.
  /// Lo llama `main()` al arrancar y cada vez que cambia la sesión.
  Future<void> cargar();

  Future<void> eliminarMascota(int id);

  /// Devuelve el id asignado.
  Future<int> guardarMascota(Mascota mascota);

  Future<int> guardarEvento(Evento evento);

  Future<void> actualizarEvento(Evento evento);

  Future<void> eliminarEvento(int id);

  Future<void> marcarEventoHecho(int id);
}
