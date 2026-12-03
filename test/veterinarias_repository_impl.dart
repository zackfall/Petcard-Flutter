import 'package:petcard/features/veterinarias/data/veterinarias_repository.dart';
import 'package:petcard/features/veterinarias/domain/veterinaria.dart';

/// Implementación en memoria SOLO para pruebas de veterinarias: no toca
/// backend ni almacenamiento del dispositivo.
///
/// La app en sí usa `VeterinariasRepositorySupabase`.
class VeterinariasRepositoryImpl extends VeterinariasRepository {
  final List<Veterinaria> _veterinarias = [];
  int _siguienteId = 1;

  /// Estado de la carga, como en la implementación remota. [fallarCargar]
  /// simula un fallo de red para probar el estado de error y el reintento.
  bool _cargando = false;
  String? _errorCarga;
  bool fallarCargar = false;

  @override
  List<Veterinaria> get veterinarias => List.unmodifiable(_veterinarias);

  @override
  bool get cargando => _cargando;

  @override
  String? get errorCarga => _errorCarga;

  @override
  Future<void> cargar() async {
    _cargando = true;
    _errorCarga = null;
    notifyListeners();
    _cargando = false;
    _errorCarga = fallarCargar
        ? 'Sin conexión a internet. Revisa tu red e inténtalo de nuevo.'
        : null;
    notifyListeners();
  }

  @override
  Veterinaria? porId(int id) {
    for (final v in _veterinarias) {
      if (v.id == id) return v;
    }
    return null;
  }

  @override
  Future<int> guardar(Veterinaria veterinaria) async {
    final id = _siguienteId++;
    _veterinarias.add(veterinaria.copyWith(id: id));
    _veterinarias.sort((a, b) => a.nombre.compareTo(b.nombre));
    notifyListeners();
    return id;
  }

  @override
  Future<void> eliminar(int id) async {
    _veterinarias.removeWhere((v) => v.id == id);
    notifyListeners();
  }
}
