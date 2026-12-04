import 'package:flutter/foundation.dart';

import '../../../shared/fechas.dart';
import '../data/mascotas_repository.dart';
import '../../../shared/errores_red.dart';

/// Fila de mascota ya formateada para la lista de Mascotas.
@immutable
class MascotaItem {
  const MascotaItem({
    required this.id,
    required this.nombre,
    required this.proximo,
    this.fotoPath,
  });

  final int id;
  final String nombre;

  /// "Próx. Seguimiento: Hoy" / "Sin seguimientos".
  final String proximo;

  /// Foto elegida por la usuaria (null = ícono) para el avatar de la lista.
  final String? fotoPath;
}

/// Estado único de la pantalla Mascotas.
@immutable
class MascotasUiState {
  const MascotasUiState({
    this.mascotas = const [],
    this.cargando = true,
    this.error,
  });

  final List<MascotaItem> mascotas;
  final bool cargando;

  /// Fallo de la última carga remota (null = todo bien).
  final String? error;
}

class MascotasViewModel extends ChangeNotifier {
  MascotasViewModel({required this._repositorio}) {
    _estado = _leer();
    _repositorio.addListener(_alCambiarRepositorio);
  }

  final MascotasRepository _repositorio;
  late MascotasUiState _estado;

  MascotasUiState get estado => _estado;

  MascotasUiState _leer() {
    final hoy = hoyInicio();
    return MascotasUiState(
      cargando: _repositorio.cargando,
      error: _repositorio.errorCarga,
      mascotas: [
        for (final m in _repositorio.mascotas)
          MascotaItem(
            id: m.id,
            nombre: m.nombre,
            proximo: _proximo(m.id, hoy),
            fotoPath: m.fotoPath,
          ),
      ],
    );
  }

  String _proximo(int mascotaId, DateTime hoy) {
    final futuros =
        _repositorio
            .eventosDeMascota(mascotaId)
            .where((e) => !e.hecho && !e.fecha.isBefore(hoy))
            .toList()
          ..sort((a, b) => a.fecha.compareTo(b.fecha));
    if (futuros.isEmpty) return 'Sin seguimientos';
    final fecha = futuros.first.fecha;
    final dias = fecha.difference(hoy).inDays;
    final cuando = dias == 0
        ? 'Hoy'
        : dias == 1
        ? 'Mañana'
        : '${fecha.day}/${fecha.month}';
    return 'Próx. Seguimiento: $cuando';
  }

  void _alCambiarRepositorio() {
    _estado = _leer();
    notifyListeners();
  }

  /// Papelera de la lista: elimina la mascota (y sus eventos, vía el repo).
  /// Devuelve el mensaje de error, o null si salió bien.
  Future<String?> onEliminar(int id) async {
    try {
      await _repositorio.eliminarMascota(id);
      return null;
    } catch (e) {
      return mensajeDeErrorRed(e);
    }
  }

  /// Reintenta la carga remota tras un fallo de red (el resultado queda
  /// en `errorCarga` del repositorio, que esta pantalla refleja en `error`).
  Future<void> onReintentar() => _repositorio.cargar();

  @override
  void dispose() {
    _repositorio.removeListener(_alCambiarRepositorio);
    super.dispose();
  }
}
