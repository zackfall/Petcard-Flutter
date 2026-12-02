import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';

/// Estado único de la pantalla Iniciar Sesión.
@immutable
class IngresoUiState {
  const IngresoUiState({
    this.email = '',
    this.password = '',
    this.error,
    this.enviando = false,
  });

  final String email;
  final String password;

  /// Error a mostrar bajo el botón (null = sin error).
  final String? error;

  /// true mientras se espera la respuesta del repositorio.
  final bool enviando;

  bool get puedeEntrar => email.isNotEmpty && password.isNotEmpty && !enviando;

  IngresoUiState copiar({
    String? email,
    String? password,
    Object? error = _sinCambio,
    bool? enviando,
  }) => IngresoUiState(
    email: email ?? this.email,
    password: password ?? this.password,
    error: identical(error, _sinCambio) ? this.error : error as String?,
    enviando: enviando ?? this.enviando,
  );

  static const _sinCambio = Object();
}

class IngresoViewModel extends ChangeNotifier {
  IngresoViewModel({required this._auth});

  final AuthRepository _auth;
  IngresoUiState _estado = const IngresoUiState();

  IngresoUiState get estado => _estado;

  void onEmailChange(String valor) {
    _estado = _estado.copiar(email: valor, error: null);
    notifyListeners();
  }

  void onPasswordChange(String valor) {
    _estado = _estado.copiar(password: valor, error: null);
    notifyListeners();
  }

  /// Intenta entrar; si el repositorio lanza [AuthException] el mensaje se
  /// muestra en pantalla y la sesión no cambia.
  Future<void> onEntrar() async {
    if (!_estado.puedeEntrar) return;
    _estado = _estado.copiar(enviando: true, error: null);
    notifyListeners();
    try {
      await _auth.iniciarSesion(
        email: _estado.email.trim(),
        password: _estado.password,
      );
      // Éxito: la sesión cambió y go_router redirige solo (refreshListenable).
      _estado = const IngresoUiState();
    } on AuthException catch (e) {
      _estado = _estado.copiar(enviando: false, error: e.mensaje);
    } catch (_) {
      _estado = _estado.copiar(
        enviando: false,
        error: 'No se pudo iniciar sesión. Inténtalo de nuevo.',
      );
    }
    notifyListeners();
  }
}
