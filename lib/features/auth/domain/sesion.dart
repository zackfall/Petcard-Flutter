import 'package:flutter/foundation.dart';

/// Sesión del usuario autenticado.
@immutable
class Sesion {
  const Sesion({
    required this.email,
    required this.nombre,
    required this.token,
    this.expira,
  });

  final String email;
  final String nombre;

  /// JWT guardado en `flutter_secure_storage`.
  final String token;

  /// Vencimiento del token (null cuando la implementación no lo informa).
  final DateTime? expira;
}
