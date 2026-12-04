import 'package:flutter/foundation.dart';

/// Estado único de la pantalla Privacidad de datos.
@immutable
class PrivacidadUiState {
  const PrivacidadUiState({
    this.titulo = 'Privacidad de datos',
    this.encabezado = 'Tus datos viajan cifrados y protegidos',
    this.descripcion =
        'PetCard guarda mascotas, eventos y veterinarias en Supabase, '
        'identificando a cada usuario con su sesión.',
    this.puntos = const [
      'Requiere iniciar sesión: cada usuario solo ve sus propios datos '
          '(reglas a nivel de fila en el servidor).',
      'El token de sesión se guarda cifrado en el almacenamiento seguro '
          'del dispositivo.',
      'No se comparten con terceros.',
      'Al cerrar sesión se descargan los datos de la memoria del '
          'dispositivo.',
    ],
  });

  final String titulo;
  final String encabezado;
  final String descripcion;
  final List<String> puntos;
}

/// Estado fijo: el texto del diseño vive en el UiState y la vista solo lo pinta.
class PrivacidadViewModel extends ChangeNotifier {
  final PrivacidadUiState estado = const PrivacidadUiState();
}
