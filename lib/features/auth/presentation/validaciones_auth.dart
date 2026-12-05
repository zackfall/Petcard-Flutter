// Validaciones compartidas por los formularios de acceso.
//
// Se usan en `TextFormField.validator` para mostrar el mensaje debajo del
// campo (inline). No sustituyen la validación del repositorio/Supabase.

/// Email obligatorio y con formato `usuario@dominio.algo`.
String? validarEmail(String? valor) {
  final email = valor?.trim() ?? '';
  if (email.isEmpty) return 'Ingresa tu email.';
  final patron = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  if (!patron.hasMatch(email)) return 'Ingresa un email válido.';
  return null;
}

/// Contraseña obligatoria y de al menos 6 caracteres.
String? validarPassword(String? valor) {
  final password = valor ?? '';
  if (password.isEmpty) return 'Ingresa tu contraseña.';
  if (password.length < 6) {
    return 'La contraseña debe tener al menos 6 caracteres.';
  }
  return null;
}

/// Confirmación obligatoria e idéntica a [password].
String? validarConfirmacion(String? valor, String password) {
  final confirmacion = valor ?? '';
  if (confirmacion.isEmpty) return 'Repite la contraseña.';
  if (confirmacion != password) return 'Las contraseñas no coinciden.';
  return null;
}

/// Nombre obligatorio para crear la cuenta.
String? validarNombreCuenta(String? valor) {
  if ((valor ?? '').trim().isEmpty) return 'Ingresa tu nombre.';
  return null;
}
