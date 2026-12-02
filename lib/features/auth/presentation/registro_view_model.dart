import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';

/// Estado único de la pantalla Crear Cuenta.
@immutable
class RegistroUiState {
  const RegistroUiState({
    this.nombre = '',
    this.email = '',
    this.password = '',
    this.confirmacion = '',
    this.error,
    this.enviando = false,
  });

  final String nombre;
  final String email;
  final String password;

  /// Repetición de la contraseña (validada en la vista/VM, no se envía).
  final String confirmacion;
  final String? error;
  final bool enviando;

  bool get puedeRegistrar =>
      nombre.isNotEmpty &&
      email.isNotEmpty &&
      password.isNotEmpty &&
      confirmacion.isNotEmpty &&
      !enviando;

  RegistroUiState copiar({
    String? nombre,
    String? email,
    String? password,
    String? confirmacion,
    Object? error = _sinCambio,
    bool? enviando,
  }) => RegistroUiState(
    nombre: nombre ?? this.nombre,
    email: email ?? this.email,
    password: password ?? this.password,
    confirmacion: confirmacion ?? this.confirmacion,
    error: identical(error, _sinCambio) ? this.error : error as String?,
    enviando: enviando ?? this.enviando,
  );

  static const _sinCambio = Object();
}

class RegistroViewModel extends ChangeNotifier {
  RegistroViewModel({required this._auth});

  final AuthRepository _auth;
  RegistroUiState _estado = const RegistroUiState();

  RegistroUiState get estado => _estado;

  void onNombreChange(String valor) {
    _estado = _estado.copiar(nombre: valor, error: null);
    notifyListeners();
  }

  void onEmailChange(String valor) {
    _estado = _estado.copiar(email: valor, error: null);
    notifyListeners();
  }

  void onPasswordChange(String valor) {
    _estado = _estado.copiar(password: valor, error: null);
    notifyListeners();
  }

  void onConfirmacionChange(String valor) {
    _estado = _estado.copiar(confirmacion: valor, error: null);
    notifyListeners();
  }

  Future<void> onRegistrar() async {
    if (!_estado.puedeRegistrar) return;
    if (_estado.password != _estado.confirmacion) {
      _estado = _estado.copiar(error: 'Las contraseñas no coinciden.');
      notifyListeners();
      return;
    }
    _estado = _estado.copiar(enviando: true, error: null);
    notifyListeners();
    try {
      await _auth.registrar(
        nombre: _estado.nombre.trim(),
        email: _estado.email.trim(),
        password: _estado.password,
      );
      // Éxito: queda la sesión iniciada y go_router redirige solo.
      _estado = const RegistroUiState();
    } on AuthException catch (e) {
      _estado = _estado.copiar(enviando: false, error: e.mensaje);
    } catch (_) {
      _estado = _estado.copiar(
        enviando: false,
        error: 'No se pudo crear la cuenta. Inténtalo de nuevo.',
      );
    }
    notifyListeners();
  }
}
