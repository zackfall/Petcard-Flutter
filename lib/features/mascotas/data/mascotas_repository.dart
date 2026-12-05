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

  /// true mientras [cargar] está en marcha (para mostrar el spinner).
  bool get cargando;

  /// Mensaje del último fallo de red/consulta, o null si todo fue bien.
  /// Las pantallas lo pintan con el botón de reintento (documento:
  /// "informar al usuario sobre los fallos de red y ofrecer una opción
  /// de reintento").
  String? get errorCarga;

  /// Descarga los datos del usuario y los deja disponibles en memoria (los
  /// getters son síncronos). Sin sesión vigente, limpia lo que haya.
  /// Lo llama `main()` al arrancar y cada vez que cambia la sesión.
  ///
  /// Nunca propaga errores de red: los expone en [errorCarga] para que la
  /// UI muestre el estado de error y pueda reintentar con otra llamada.
  Future<void> cargar();

  Future<void> eliminarMascota(int id);

  /// Devuelve el id asignado.
  Future<int> guardarMascota(Mascota mascota);

  /// Actualiza una mascota existente por su id (`update ... where id = ...`)
  /// y refresca el estado en memoria que observan los ViewModels.
  Future<void> updatePet(Mascota mascota);

  Future<int> guardarEvento(Evento evento);

  Future<void> actualizarEvento(Evento evento);

  Future<void> eliminarEvento(int id);

  Future<void> marcarEventoHecho(int id);
}
