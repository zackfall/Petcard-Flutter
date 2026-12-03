import 'package:flutter/foundation.dart';

import '../../../shared/fechas.dart';
import '../../mascotas/data/mascotas_repository.dart';

/// Fila de evento ya formateada para la pantalla Inicio.
/// [fechaTexto] solo se usa en el historial (columna derecha).
@immutable
class InicioEventoItem {
  const InicioEventoItem({
    required this.titulo,
    required this.mascota,
    this.fechaTexto,
  });

  final String titulo;
  final String mascota;
  final String? fechaTexto;
}

/// Estado único de la pantalla Inicio.
@immutable
class InicioUiState {
  const InicioUiState({
    this.proximos = const [],
    this.historial = const [],
    this.cargando = true,
    this.error,
  });

  /// Próximos eventos de salud (máximo 3, el más cercano primero).
  final List<InicioEventoItem> proximos;

  /// Historial reciente (máximo 5, el más nuevo primero).
  final List<InicioEventoItem> historial;
  final bool cargando;

  /// Fallo de la última carga remota (null = todo bien).
  final String? error;
}

class InicioViewModel extends ChangeNotifier {
  InicioViewModel({required this._repositorio}) {
    _estado = _leer();
    _repositorio.addListener(_alCambiarRepositorio);
  }

  final MascotasRepository _repositorio;
  late InicioUiState _estado;

  InicioUiState get estado => _estado;

  InicioUiState _leer() {
    final hoy = hoyInicio();
    final eventos = _repositorio.eventos;

    final proximos =
        eventos.where((e) => !e.hecho && !e.fecha.isBefore(hoy)).toList()
          ..sort((a, b) => a.fecha.compareTo(b.fecha));
    final historial = eventos.where((e) => e.hecho).toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));

    String mascota(int mascotaId) =>
        _repositorio.mascotaPorId(mascotaId)?.nombre ?? '';

    return InicioUiState(
      cargando: _repositorio.cargando,
      error: _repositorio.errorCarga,
      proximos: [
        for (final e in proximos.take(3))
          InicioEventoItem(
            titulo:
                '${e.titulo} • ${_dia(e.fecha, hoy)}'
                '${e.horaMinutos != null ? ', ${_hora(e.horaMinutos!)}' : ''}',
            mascota: mascota(e.mascotaId),
          ),
      ],
      historial: [
        for (final e in historial.take(5))
          InicioEventoItem(
            titulo: e.titulo,
            mascota: mascota(e.mascotaId),
            fechaTexto: formatearFecha(e.fecha),
          ),
      ],
    );
  }

  void _alCambiarRepositorio() {
    _estado = _leer();
    notifyListeners();
  }

  /// Reintenta la carga remota tras un fallo de red.
  Future<void> onReintentar() => _repositorio.cargar();

  static String _dia(DateTime fecha, DateTime hoy) {
    final dias = DateTime(
      fecha.year,
      fecha.month,
      fecha.day,
    ).difference(hoy).inDays;
    if (dias == 0) return 'Hoy';
    if (dias == 1) return 'Mañana';
    return formatearFecha(fecha);
  }

  static String _hora(int minutos) {
    final h = minutos ~/ 60, min = minutos % 60;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${min.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
  }

  @override
  void dispose() {
    _repositorio.removeListener(_alCambiarRepositorio);
    super.dispose();
  }
}
