import 'package:flutter/material.dart';

/// Aviso breve inferior (SnackBar) para informar un fallo al usuario.
void mostrarAviso(BuildContext context, String mensaje) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensaje)));
}