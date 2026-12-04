import 'package:flutter/foundation.dart';

import '../../../shared/evento_ui.dart';
import '../../mascotas/data/mascotas_repository.dart';
import '../../veterinarias/data/veterinarias_repository.dart';
import '../../../shared/errores_red.dart';

/// Estado único de la pantalla Eventos pendientes.
@immutable
class PendientesUiState {
  const PendientesUiState({
    this.eventos = const [],
    this.cargando = true,
    this.hayMascotas = false,
    this.error,
  });

  final List<EventoItem> eventos;
  final bool cargando;

  /// Decide si "Nuevo evento" abre el formulario o el popup de
  /// "Aún no tienes mascotas" (la vista no consulta el repositorio).
  final bool hayMascotas;

  /// Fallo de la última carga remota (null = todo bien).
  final String? error;
}

class EventosPendientesViewModel extends ChangeNotifier {
  EventosPendientesViewModel({
    required this._repositorio,
    this._veterinarias,
  }) {
    _estado = _leer();
    // El repositorio avisa cuando cambia algo: la lista se actualiza sola
    // (equivale al Flow reactivo de Room).
    _repositorio.addListener(_alCambiarRepositorio);
    _veterinarias?.addListener(_alCambiarRepositorio);
  }

  final MascotasRepository _repositorio;

  /// Opcional: solo para resolver el nombre de la veterinaria del evento
  /// (segunda entidad maestra relacionada en la fila).
  final VeterinariasRepository? _veterinarias;
  late PendientesUiState _estado;

  PendientesUiState get estado => _estado;

  PendientesUiState _leer() {
    String? veterinaria(int? id) =>
        id == null ? null : _veterinarias?.porId(id)?.nombre;
    return PendientesUiState(
      cargando: _repositorio.cargando,
      error: _repositorio.errorCarga,
      hayMascotas: _repositorio.mascotas.isNotEmpty,
      eventos: _repositorio.pendientes
          .map(
            (e) => e.aItem(
              _repositorio.mascotaPorId(e.mascotaId)?.nombre ?? '?',
              nombreVeterinaria: veterinaria(e.veterinariaId),
            ),
          )
          .toList(),
    );
  }

  void _alCambiarRepositorio() {
    _estado = _leer();
    notifyListeners();
  }

  /// Reintenta la carga remota tras un fallo de red (el resultado queda en
  /// `errorCarga` del repositorio, que esta pantalla refleja en `error`).
  Future<void> onReintentar() => _repositorio.cargar();

/// Botón "Hecho". Devuelve el mensaje de error, o null si salió bien.
  Future<String?> onHecho(int id) async {
    try {
      await _repositorio.marcarEventoHecho(id);
      return null;
    } catch (e) {
      return mensajeDeErrorRed(e);
    }
  }

/// Papelera: elimina el evento. Devuelve el mensaje de error, o null.
  Future<String?> onEliminar(int id) async {
    try {
      await _repositorio.eliminarEvento(id);
      return null;
    } catch (e) {
      return mensajeDeErrorRed(e);
    }
  }

  @override
  void dispose() {
    _repositorio.removeListener(_alCambiarRepositorio);
    _veterinarias?.removeListener(_alCambiarRepositorio);
    super.dispose();
  }
}
