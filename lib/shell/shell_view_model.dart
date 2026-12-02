import 'package:flutter/foundation.dart';

import '../features/mascotas/data/mascotas_repository.dart';

/// Lógica de la barra de aplicación (AppBar del shell).
///
/// La vista solo pinta y navega: la pregunta "¿hay mascotas?" (que decide si
/// "Nuevo evento" abre el formulario o el popup que lleva a Agregar Mascota)
/// se responde aquí, leyendo el repositorio.
class ShellViewModel extends ChangeNotifier {
  ShellViewModel({required this._repositorio}) {
    _repositorio.addListener(_alCambiarRepositorio);
  }

  final MascotasRepository _repositorio;

  /// false → "Nuevo evento" muestra el popup de "Aún no tienes mascotas".
  bool get hayMascotas => _repositorio.mascotas.isNotEmpty;

  void _alCambiarRepositorio() => notifyListeners();

  @override
  void dispose() {
    _repositorio.removeListener(_alCambiarRepositorio);
    super.dispose();
  }
}
