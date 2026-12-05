import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/ingreso_page.dart';
import '../features/auth/presentation/registro_page.dart';
import '../features/calendario/presentation/calendario_page.dart';
import '../features/configuracion/presentation/acerca_page.dart';
import '../features/configuracion/presentation/configuracion_page.dart';
import '../features/configuracion/presentation/privacidad_page.dart';
import '../features/eventos/presentation/eventos_pendientes_page.dart';
import '../features/eventos/presentation/nuevo_evento_page.dart';
import '../features/inicio/presentation/inicio_page.dart';
import '../features/mascotas/presentation/agregar_mascota_page.dart';
import '../features/mascotas/presentation/mascotas_page.dart';
import '../features/mascotas/presentation/perfil_mascota_page.dart';
import '../features/veterinarias/presentation/veterinarias_page.dart';
import 'petcard_shell.dart';
import 'rutas.dart';

/// Router de la app (go_router en lugar de `onGenerateRoute`).
///
/// * Acceso (ingreso/registro) vive fuera del shell, con su propio Scaffold.
/// * Todo lo demás vive dentro de [PetCardShell] (AppBar + pestañas).
/// * [refreshListenable] + [_redireccionar] protegen las rutas: sin sesión
///   todo manda a /ingreso, y con sesión el acceso manda a la app.
GoRouter crearRouter(AuthRepository auth) {
  return GoRouter(
    initialLocation: Rutas.inicio,
    refreshListenable: auth,
    redirect: (context, state) => _redireccionar(state, auth),
    errorBuilder: (context, state) => _PaginaNoEncontrada(ruta: state.uri.path),
    routes: [
      // --- Acceso (fuera del shell: sin AppBar de la app ni pestañas) ---
      GoRoute(
        path: Rutas.ingreso,
        builder: (context, state) => const IngresoPage(),
      ),
      GoRoute(
        path: Rutas.registro,
        builder: (context, state) => const RegistroPage(),
      ),

      // --- Shell: AppBar + pestañas alrededor de las pantallas ---
      ShellRoute(
        builder: (context, state, child) =>
            PetCardShell(ruta: state.uri.path, child: child),
        routes: [
          GoRoute(path: Rutas.inicio, builder: (context, state) => InicioPage()),
          GoRoute(
            path: Rutas.mascotas,
            builder: (context, state) => MascotasPage(),
          ),
          GoRoute(
            path: Rutas.eventosPendientes,
            builder: (context, state) => EventosPendientesPage(),
          ),
          GoRoute(
            path: Rutas.calendario,
            builder: (context, state) => CalendarioPage(),
          ),
          GoRoute(
            path: Rutas.configuracion,
            builder: (context, state) => const ConfiguracionPage(),
          ),
          GoRoute(
            path: Rutas.privacidad,
            builder: (context, state) => const PrivacidadPage(),
          ),
          GoRoute(
            path: Rutas.acerca,
            builder: (context, state) => const AcercaPage(),
          ),

          // --- Rutas apiladas (con botón atrás) ---
          GoRoute(
            path: Rutas.perfilMascotaPatron,
            builder: (context, state) => PerfilMascotaPage(
              mascotaId: int.parse(state.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: Rutas.agregarMascota,
            builder: (context, state) => const AgregarMascotaPage(),
          ),
          GoRoute(
            path: Rutas.editarMascotaPatron,
            builder: (context, state) => AgregarMascotaPage(
              mascotaId: int.parse(state.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: Rutas.nuevoEvento,
            builder: (context, state) => const NuevoEventoPage(),
          ),
          GoRoute(
            path: Rutas.veterinarias,
            builder: (context, state) => const VeterinariasPage(),
          ),
        ],
      ),
    ],
  );
}

/// Guardia de rutas: todo salvo el acceso exige sesión, y el acceso con
/// sesión ya iniciada manda a la app.
String? _redireccionar(GoRouterState state, AuthRepository auth) {
  final ruta = state.matchedLocation;
  final esAcceso = ruta == Rutas.ingreso || ruta == Rutas.registro;

  if (!auth.autenticado) {
    return esAcceso ? null : Rutas.ingreso;
  }
  if (esAcceso) {
    return Rutas.inicio;
  }
  return null;
}

class _PaginaNoEncontrada extends StatelessWidget {
  const _PaginaNoEncontrada({required this.ruta});

  final String ruta;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PetCard')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('No encuentro "$ruta".'),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => context.go(Rutas.inicio),
              child: const Text('Ir al inicio'),
            ),
          ],
        ),
      ),
    );
  }
}
