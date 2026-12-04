import 'package:flutter/foundation.dart';

import '../../../shared/errores_red.dart';
import '../data/veterinarias_repository.dart';
import '../domain/veterinaria.dart';

/// Estado único de la pantalla Veterinarias.
@immutable
class VeterinariasUiState {
  const VeterinariasUiState({
    this.veterinarias = const [],
    this.cargando = true,
    this.error,
  });

  final List<Veterinaria> veterinarias;
  final bool cargando;

  /// Fallo de la última carga remota (null = todo bien).
  final String? error;
}

class VeterinariasViewModel extends ChangeNotifier {
  VeterinariasViewModel({required this._repositorio}) {
    _estado = _leer();
    _repositorio.addListener(_alCambiarRepositorio);
  }

  final VeterinariasRepository _repositorio;
  late VeterinariasUiState _estado;

  VeterinariasUiState get estado => _estado;

  VeterinariasUiState _leer() => VeterinariasUiState(
    veterinarias: _repositorio.veterinarias,
    cargando: _repositorio.cargando,
    error: _repositorio.errorCarga,
  );

  void _alCambiarRepositorio() {
    _estado = _leer();
    notifyListeners();
  }

  /// Reintenta la carga remota tras un fallo de red (el repositorio
  /// expone el resultado en `errorCarga`).
  Future<void> onReintentar() => _repositorio.cargar();

  /// Valida y guarda. Devuelve null si se guardó, o el mensaje de error
  /// a mostrar en el formulario (validación de negocio en el ViewModel).
  Future<String?> onGuardar({
    required String nombre,
    String? telefono,
    String? direccion,
  }) async {
    final limpio = nombre.trim();
    if (limpio.isEmpty) {
      return 'El nombre es obligatorio.';
    }
    try {
      await _repositorio.guardar(
        Veterinaria(
          nombre: limpio,
          telefono: _opcional(telefono),
          direccion: _opcional(direccion),
        ),
      );
      return null;
    } catch (e) {
      return mensajeDeErrorRed(e);
    }
  }

   Future<String?> onEliminar(int id) async {
    try {
      await _repositorio.eliminar(id);
      return null;
    } catch (e) {
      return mensajeDeErrorRed(e);
    }
  }

  static String? _opcional(String? texto) {
    final limpio = texto?.trim();
    return limpio == null || limpio.isEmpty ? null : limpio;
  }

  @override
  void dispose() {
    _repositorio.removeListener(_alCambiarRepositorio);
    super.dispose();
  }
}
