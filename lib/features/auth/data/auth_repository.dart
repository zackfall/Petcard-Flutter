import 'package:flutter/foundation.dart';

import '../domain/sesion.dart';

/// Contrato de autenticación (sign up / sign in / sign out).
///
/// Los ViewModels dependen SOLO de esta clase. En la app la implementa
/// `AuthRepositorySupabase` (JWT de Supabase Auth guardado en
/// flutter_secure_storage); en las pruebas, un doble falso. Cambiar de
/// backend no toca ViewModels ni vistas.
abstract class AuthRepository extends ChangeNotifier {
  /// Sesión vigente, o null si no hay nadie autenticado.
  Sesion? get sesion;

  bool get autenticado => sesion != null;

  /// Lee el token guardado y restaura la sesión. Se llama una vez en `main()`
  /// antes de `runApp`.
  Future<void> restaurarSesion();

  /// Lanza [AuthException] si las credenciales no son válidas.
  Future<void> iniciarSesion({required String email, required String password});

  /// Crea la cuenta y deja la sesión iniciada.
  /// Lanza [AuthException] si la cuenta ya existe o el dato no es válido.
  Future<void> registrar({
    required String nombre,
    required String email,
    required String password,
  });

  /// Borra el token y cierra la sesión.
  Future<void> cerrarSesion();
}

/// Error de autenticación mostrado en las pantallas de acceso.
class AuthException implements Exception {
  const AuthException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}
