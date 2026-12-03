import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/eventos/presentation/nuevo_evento_page.dart';
import 'navegacion.dart';
import 'petcard_bottom_bar.dart';
import 'rutas.dart';
import 'shell_view_model.dart';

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

  List<Widget> _acciones(BuildContext context, ShellViewModel vm) {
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
    if (ruta == Rutas.eventosPendientes) {
      return [
        IconButton(
          tooltip: 'Veterinarias',
          onPressed: () => context.push(Rutas.veterinarias),
          icon: const Icon(Icons.local_hospital),
        ),
        IconButton(
          tooltip: 'Nuevo evento',
          onPressed: () =>
              NuevoEventoPage.abrir(context, hayMascotas: vm.hayMascotas),
          icon: const Icon(Icons.add),
        ),
      ];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final esRutaRaiz = Rutas.rutasRaiz.contains(ruta);
    final vm = context.watch<ShellViewModel>();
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
        actions: _acciones(context, vm),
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
