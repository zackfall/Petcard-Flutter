import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../domain/sesion.dart';
import 'auth_repository.dart';

/// Implementación REAL de [AuthRepository] sobre Supabase Auth: sign up /
/// sign in con JWT, cierre de sesión y restauración automática.
///
/// El token lo persiste `AlmacenSeguro` (flutter_secure_storage). Los
/// ViewModels y las vistas solo conocen [AuthRepository], así que cambiar de
/// backend no los toca.
class AuthRepositorySupabase extends AuthRepository {
  AuthRepositorySupabase({sb.SupabaseClient? cliente})
    : _supabase = cliente ?? sb.Supabase.instance.client {
    // Cambios de sesión (login, logout, refresh) → notifica al router.
    _supabase.auth.onAuthStateChange.listen((_) => _sincronizar());
  }

  final sb.SupabaseClient _supabase;
  Sesion? _sesion;

  @override
  Sesion? get sesion => _sesion;

  @override
  Future<void> restaurarSesion() async {
    // Supabase ya restaura el JWT (guardado por `AlmacenSeguro` en
    // flutter_secure_storage) al iniciar; aquí lo volcamos a la sesión.
    _sincronizar();
  }

  @override
  Future<void> iniciarSesion({
    required String email,
    required String password,
  }) async {
    try {
      await _supabase.auth.signInWithPassword(email: email, password: password);
      _sincronizar();
    } on sb.AuthException catch (e) {
      throw AuthException(_traducir(e.message));
    } on Exception {
      throw const AuthException('No se pudo conectar. Revisa tu conexión.');
    }
  }

  @override
  Future<void> registrar({
    required String nombre,
    required String email,
    required String password,
  }) async {
    if (password.length < 6) {
      throw const AuthException(
        'La contraseña debe tener al menos 6 caracteres.',
      );
    }
    try {
      final respuesta = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'nombre': nombre.trim()},
      );
      if (respuesta.session == null) {
        // El proyecto pide confirmar el email: aún no hay JWT.
        throw const AuthException(
          'Revisa tu email y confirma la cuenta para entrar.',
        );
      }
      _sincronizar();
    } on AuthException {
      rethrow;
    } on sb.AuthException catch (e) {
      throw AuthException(_traducir(e.message));
    } on Exception {
      throw const AuthException('No se pudo crear la cuenta. Inténtalo otra vez.');
    }
  }

  @override
  Future<void> cerrarSesion() async {
    await _supabase.auth.signOut();
    _sincronizar();
  }

  /// Vuelca el JWT vigente de Supabase al estado de sesión de la app.
  void _sincronizar() {
    final jwt = _supabase.auth.currentSession;
    final usuario = _supabase.auth.currentUser;
    if (jwt == null || usuario == null) {
      if (_sesion != null) {
        _sesion = null;
        notifyListeners();
      }
      return;
    }
    final nueva = Sesion(
      email: usuario.email ?? '',
      nombre:
          (usuario.userMetadata?['nombre'] as String?)?.trim().isNotEmpty ==
                  true
              ? usuario.userMetadata!['nombre'] as String
              : (usuario.email ?? ''),
      token: jwt.accessToken,
      expira: jwt.expiresAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(jwt.expiresAt! * 1000),
    );
    if (nueva.token != _sesion?.token || nueva.email != _sesion?.email) {
      _sesion = nueva;
      notifyListeners();
    }
  }

  /// Los mensajes de Supabase llegan en inglés; la UI es en español.
  static String _traducir(String? mensaje) {
    final texto = mensaje ?? '';
    if (texto.contains('Invalid login credentials')) {
      return 'Email o contraseña incorrectos.';
    }
    if (texto.contains('User already registered') ||
        texto.contains('already been registered')) {
      return 'Ese email ya está registrado.';
    }
    if (texto.contains('Password should be at least')) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    if (texto.contains('Email not confirmed')) {
      return 'Confirma tu email antes de entrar.';
    }
    if (texto.isEmpty) return 'No se pudo completar la operación.';
    return texto;
  }
}
