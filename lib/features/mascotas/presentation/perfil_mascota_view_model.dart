import 'package:flutter/foundation.dart';

import '../data/mascotas_repository.dart';
import '../domain/evento.dart';
import '../domain/mascota.dart';

/// Estado único del Perfil de Mascota.
@immutable
class PerfilMascotaUiState {
  const PerfilMascotaUiState({
    this.cargando = true,
    this.mascota,
    this.eventos = const [],
    this.error,
  });

  final bool cargando; // true → la pantalla muestra el círculo girando
  final Mascota? mascota; // "?" = puede ser null

  /// Más reciente primero.
  final List<Evento> eventos;

  /// Fallo de la última carga remota (null = todo bien).
  // Si no hubo internet, aquí queda el mensaje. La pantalla lo usa
  // para mostrar el error con un botón "Reintentar".
  final String? error;

  // Atajo: ¿se encontró la mascota? true si no es null.
  // La pantalla lo usa para decidir entre mostrar el perfil o
  // "No se encontró la mascota".
  bool get encontrada => mascota != null;

  /// "Golden Retriever • 3 años"
  // El texto que va debajo del nombre. "?." significa: "si hay mascota,
  // pídele su lineaPerfil; si no hay, devuelve null". Y "?? ''" significa:
  // "si salió null, usa un texto vacío".
  String get subtitulo => mascota?.lineaPerfil ?? '';
}

class PerfilMascotaViewModel extends ChangeNotifier {
  PerfilMascotaViewModel({
    required this._repositorio,
    required this._mascotaId,
  }) {
    _estado = _leer();
    // El repositorio avisa cuando cambia algo (nueva mascota, nuevo evento).
    _repositorio.addListener(_alCambiarRepositorio);
  }

  final MascotasRepository _repositorio;
  final int _mascotaId; // Qué mascota estamos mostrando
  late PerfilMascotaUiState _estado;

  // Para que la pantalla pueda LEER el estado (pero no cambiarlo directamente).
  PerfilMascotaUiState get estado => _estado;

  PerfilMascotaUiState _leer() {
    // Trae los eventos de esta mascota y los ordena.
    // "[...lista]" = hace una COPIA, para no ordenar la lista original de la bodega.
    // ".." = "y además, a esa copia, ordénala".
    final eventos = [..._repositorio.eventosDeMascota(_mascotaId)]
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
    return PerfilMascotaUiState(
      // Antes decía siempre "cargando: false".
      // Ahora le pregunta al repositorio si de verdad está descargando.
      // Si lo está, la pantalla muestra el círculo girando.
      cargando: _repositorio.cargando,
      error: _repositorio.errorCarga,
      mascota: _repositorio.mascotaPorId(_mascotaId),
      eventos: eventos,
    );
  }

  // Se ejecuta solo, cada vez que el repositorio grita notifyListeners().
  // Hace 2 cosas: toma una foto nueva y grita para que la pantalla se redibuje.
  void _alCambiarRepositorio() {
    _estado = _leer();
    notifyListeners();
  }

  /// Reintenta la carga remota tras un fallo de red.
  Future<void> onReintentar() => _repositorio.cargar();

  // dispose: se ejecuta cuando la pantalla se cierra.
  @override
  void dispose() {
    _repositorio.removeListener(_alCambiarRepositorio);
    super.dispose();
  }
}
