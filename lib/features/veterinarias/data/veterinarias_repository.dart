import 'package:flutter/foundation.dart';

import '../domain/veterinaria.dart';

/// Contrato del repositorio de veterinarias (segunda entidad maestra).
///
/// Los ViewModels dependen SOLO de esta clase. La implementación de la app
/// es `VeterinariasRepositorySupabase` (datos en el backend, sin
/// persistencia local de negocio); en las pruebas se usa un doble en
/// memoria. Mismo patrón que [MascotasRepository].
abstract class VeterinariasRepository extends ChangeNotifier {
  List<Veterinaria> get veterinarias;

  /// true mientras [cargar] está en marcha (para mostrar el spinner).
  bool get cargando;

  /// Mensaje del último fallo de red/consulta, o null si todo fue bien.
  String? get errorCarga;

  /// Descarga las veterinarias del usuario. Sin sesión vigente, limpia lo
  /// que haya. Nunca propaga errores de red: los expone en [errorCarga].
  Future<void> cargar();

  Veterinaria? porId(int id);

  /// Devuelve el id asignado.
  Future<int> guardar(Veterinaria veterinaria);

  Future<void> eliminar(int id);
}
