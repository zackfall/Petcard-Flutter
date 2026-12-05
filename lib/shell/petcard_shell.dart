import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'navegacion.dart';
import 'petcard_bottom_bar.dart';
import 'rutas.dart';

const destinosPrincipales = [
  DestinoBottomBar(ruta: Rutas.inicio, etiqueta: 'Inicio', icono: Icons.home),
  DestinoBottomBar(
    ruta: Rutas.mascotas,
    etiqueta: 'Mascotas',
    icono: Icons.pets,
  ),
  DestinoBottomBar(
    ruta: Rutas.eventosPendientes,
    etiqueta: 'Salud',
    icono: Icons.monitor_heart,
  ),
  DestinoBottomBar(
    ruta: Rutas.calendario,
    etiqueta: 'Calendario',
    icono: Icons.calendar_month,
  ),
];

/// Shell de go_router: el AppBar + las pestañas rodean a la página activa.
///
/// Sustituye al `Navigator(onGenerateRoute:)` de antes: [ruta] llega del
/// router (`state.uri.path`) y la navegación es `context.go/push`.
class PetCardShell extends StatelessWidget {
  const PetCardShell({super.key, required this.ruta, required this.child});

  /// Ruta actual: define el título, la pestaña activa y las acciones.
  final String ruta;

  /// Página activa (la construye el router).
  final Widget child;

  /// Acciones del AppBar por ruta. La pestaña Salud no tiene: su botón
  /// verde (FAB) despliega las opciones de creación desde la propia página.
  List<Widget> _acciones(BuildContext context) {
    // Lápiz en el AppBar del perfil: reutiliza el formulario en modo edición.
    const prefijoPerfil = '/perfil_mascota/';
    if (ruta.startsWith(prefijoPerfil)) {
      final id = int.tryParse(ruta.substring(prefijoPerfil.length));
      if (id != null) {
        return [
          IconButton(
            tooltip: 'Editar mascota',
            onPressed: () => context.push(Rutas.editarMascota(id)),
            icon: const Icon(Icons.edit_outlined),
          ),
        ];
      }
    }
    if (ruta == Rutas.inicio) {
      return [
        IconButton(
          tooltip: 'Recordatorios',
          onPressed: () => context.go(Rutas.eventosPendientes),
          icon: const Icon(Icons.notifications),
        ),
        IconButton(
          tooltip: 'Configuración',
          onPressed: () => context.push(Rutas.configuracion),
          icon: const Icon(Icons.settings),
        ),
      ];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final esRutaRaiz = Rutas.rutasRaiz.contains(ruta);
    // La navegación siempre es la barra de pestañas inferior, en cualquier
    // ancho de pantalla; el contenido de cada página se acota y centra con
    // `ContenidoAdaptable` (ver `shared/adaptable.dart`).
    return Scaffold(
      appBar: AppBar(
        title: Text(Rutas.titulo(ruta)),
        leading: esRutaRaiz
            ? null
            : IconButton(
                tooltip: 'Atrás',
                onPressed: () => volverAtras(context),
                icon: const Icon(Icons.arrow_back),
              ),
        actions: _acciones(context),
      ),
      bottomNavigationBar: PetCardBottomBar(
        destinos: destinosPrincipales,
        rutaActual: ruta,
        alNavegar: (destino) => context.go(destino),
      ),
      body: child,
    );
  }
}
