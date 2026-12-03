import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../shared/errores_red.dart';
import '../domain/veterinaria.dart';
import 'veterinarias_repository.dart';

/// Implementación remota de [VeterinariasRepository] sobre Supabase.
///
/// La tabla `veterinarias` vive en el backend (sin negocio local) y solo
/// se mantiene en memoria como caché de lectura, recargada con [cargar].
class VeterinariasRepositorySupabase extends VeterinariasRepository {
  VeterinariasRepositorySupabase({sb.SupabaseClient? cliente})
    : _supabase = cliente ?? sb.Supabase.instance.client;

  final sb.SupabaseClient _supabase;

  List<Veterinaria> _veterinarias = [];
  bool _cargando = false;
  String? _errorCarga;

  @override
  List<Veterinaria> get veterinarias => List.unmodifiable(_veterinarias);

  @override
  bool get cargando => _cargando;

  @override
  String? get errorCarga => _errorCarga;

  @override
  Future<void> cargar() async {
    final usuario = _supabase.auth.currentUser;
    if (usuario == null) {
      _veterinarias = [];
      _cargando = false;
      _errorCarga = null;
      notifyListeners();
      return;
    }
    _cargando = true;
    _errorCarga = null;
    notifyListeners();
    try {
      final filas = await _supabase
          .from('veterinarias')
          .select()
          .eq('user_id', usuario.id)
          .order('nombre');
      _veterinarias = [for (final fila in filas) _desde(fila)];
      _errorCarga = null;
    } catch (e) {
      _errorCarga = mensajeDeErrorRed(e);
    } finally {
      _cargando = false;
      notifyListeners();
    }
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
    final usuario = _requerirUsuario();
    final fila = await _supabase
        .from('veterinarias')
        .insert({
          'user_id': usuario.id,
          'nombre': veterinaria.nombre,
          'telefono': veterinaria.telefono,
          'direccion': veterinaria.direccion,
          'notas': veterinaria.notas,
        })
        .select()
        .single();
    final guardada = _desde(fila);
    _veterinarias = [..._veterinarias, guardada]
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
    notifyListeners();
    return guardada.id;
  }

  @override
  Future<void> eliminar(int id) async {
    await _supabase.from('veterinarias').delete().eq('id', id);
    _veterinarias = _veterinarias.where((v) => v.id != id).toList();
    notifyListeners();
  }

  sb.User _requerirUsuario() {
    final usuario = _supabase.auth.currentUser;
    if (usuario == null) {
      throw const VeterinariasException('Tu sesión expiró. Vuelve a entrar.');
    }
    return usuario;
  }

  Veterinaria _desde(Map<String, dynamic> fila) => Veterinaria(
    id: fila['id'] as int,
    nombre: fila['nombre'] as String,
    telefono: fila['telefono'] as String?,
    direccion: fila['direccion'] as String?,
    notas: fila['notas'] as String?,
  );
}

/// Error de datos mostrado en la pantalla de veterinarias.
class VeterinariasException implements Exception {
  const VeterinariasException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}
