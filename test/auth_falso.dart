import 'package:flutter/foundation.dart';

import 'package:petcard/features/auth/data/auth_repository.dart';
import 'package:petcard/features/auth/domain/sesion.dart';

/// Implementación falsa de [AuthRepository] para pruebas: no toca plataforma
/// alguna (ni secure storage ni preferencias). Arranca [autenticado] = false;
/// y dispara `notifyListeners` para que el router reactive cambie de ruta.
///
/// [ChangeNotifier] ya se mezcla en la firma de la clase, por eso no
/// volvemos a `with ChangeNotifier`.
class AuthRepositoryFalso extends AuthRepository {
  AuthRepositoryFalso({bool autenticado = false, String passwordValida = 'secreta'})
      : _sesion = autenticado
            ? const Sesion(
                email: 'prueba@petcard.app',
                nombre: 'Prueba',
                token: 'token-falso',
              )
            : null,
        passwordValida_ = passwordValida;

  /// Única contraseña que [iniciarSesion] acepta: la equivocada reproduce
  /// el error que se muestra en pantalla.
  final String passwordValida_;

  Sesion? _sesion;

  @override
  Sesion? get sesion => _sesion;

  @override
  Future<void> restaurarSesion() async {
    notifyListeners();
  }

  @override
  Future<void> iniciarSesion({
    required String email,
    required String password,
  }) async {
    if (password != passwordValida_) {
      throw const AuthException('Email o contraseña incorrectos.');
    }
    _sesion = Sesion(email: email, nombre: email, token: 'token-falso');
    notifyListeners();
  }

  @override
  Future<void> registrar({
    required String nombre,
    required String email,
    required String password,
  }) async {
    _sesion = Sesion(email: email, nombre: nombre, token: 'token-falso');
    notifyListeners();
  }

  @override
  Future<void> cerrarSesion() async {
    _sesion = null;
    notifyListeners();
  }
}