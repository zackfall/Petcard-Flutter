/// Catálogo de rutas: paths de go_router (siempre con "/" inicial) que usan
/// el router, el shell y las páginas para navegar con `context.push/go`.
abstract final class Rutas {
  // --- Acceso (fuera del shell: sin AppBar de la app ni pestañas) ---
  static const ingreso = '/ingreso';
  static const registro = '/registro';

  // --- Pestañas principales (rutas raíz, sin botón atrás) ---
  static const inicio = '/inicio';
  static const mascotas = '/mascotas';
  static const eventosPendientes = '/eventos_pendientes';
  static const calendario = '/calendario';

  // --- Pantallas apiladas (con botón atrás) ---
  static const configuracion = '/configuracion';
  static const privacidad = '/privacidad';
  static const acerca = '/acerca';
  static const agregarMascota = '/agregar_mascota';
  static const editarMascotaPatron = '/editar_mascota/:id';
  static String editarMascota(int id) => '/editar_mascota/$id';
  static const nuevoEvento = '/nuevo_evento';
  static const veterinarias = '/veterinarias';

  /// Patrón de la ruta con parámetro (para declarar la GoRoute) y la función
  /// que arma la ruta concreta: `context.push(Rutas.perfilMascota(7))`.
  static const perfilMascotaPatron = '/perfil_mascota/:id';
  static String perfilMascota(int id) => '/perfil_mascota/$id';

  static const rutasRaiz = {inicio, mascotas, eventosPendientes, calendario};

  /// Título del AppBar para una ruta (con o sin "/" inicial, con o sin
  /// parámetros). Lo que no se conoce muestra el título de la app.
  static String titulo(String? ruta) {
    final limpia = ruta == null
        ? ''
        : (ruta.startsWith('/') ? ruta.substring(1) : ruta);
    if (limpia.startsWith('perfil_mascota/')) return 'Perfil de Mascota';
    if (limpia.startsWith('editar_mascota/')) return 'Editar Mascota';
    return switch (limpia) {
      'inicio' => 'PetCard',
      'mascotas' => 'Mascotas',
      'eventos_pendientes' => 'Evento de Salud',
      'calendario' => 'Calendario',
      'configuracion' => 'Configuración',
      'privacidad' => 'Privacidad de datos',
      'acerca' => 'Acerca de PetCard',
      'agregar_mascota' => 'Agregar Mascota',
      'nuevo_evento' => 'Nuevo Evento',
      'veterinarias' => 'Veterinarias',
      _ => 'PetCard',
    };
  }
}
