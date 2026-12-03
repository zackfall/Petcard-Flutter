import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Mensaje amigable para un fallo de red o de consulta al servicio remoto.
///
/// Lo usan los repositorios para exponer `errorCarga` (el documento exige
/// "informar al usuario sobre los fallos de red"): nunca se muestra el
/// error crudo del SDK al usuario.
String mensajeDeErrorRed(Object e) {
  if (e is SocketException) {
    return 'Sin conexión a internet. Revisa tu red e inténtalo de nuevo.';
  }
  if (e is AuthException) {
    return 'Tu sesión expiró. Vuelve a entrar.';
  }
  if (e is PostgrestException) {
    return 'El servidor no respondió (${e.message}). Inténtalo de nuevo.';
  }
  return 'No se pudo conectar con el servidor. Revisa tu conexión e inténtalo de nuevo.';
}
