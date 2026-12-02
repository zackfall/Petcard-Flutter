import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'rutas.dart';

/// Vuelve a la pantalla anterior de la pila de go_router.
///
/// Si no hay nada debajo (la ruta se abrió por enlace directo) se va a
/// [respaldo] para no quedar en un callejón sin salida.
void volverAtras(BuildContext context, {String respaldo = Rutas.inicio}) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(respaldo);
  }
}
