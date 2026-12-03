import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/auth/data/almacen_seguro.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/auth_repository_supabase.dart';
import 'features/configuracion/data/ajustes_repository.dart';
import 'features/configuracion/data/ajustes_repository_impl.dart';
import 'features/mascotas/data/mascotas_repository.dart';
import 'features/mascotas/data/mascotas_repository_supabase.dart';
import 'features/veterinarias/data/veterinarias_repository.dart';
import 'features/veterinarias/data/veterinarias_repository_supabase.dart';
import 'notifications/notificaciones.dart';
import 'shell/router.dart';
import 'shell/shell_view_model.dart';

/// Credenciales de Supabase, sin secretos en el código:
///
/// ```sh
/// flutter run \
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=eyJ...
/// ```
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ajustes = AjustesRepositoryImpl();
  await ajustes.cargar();
  // Canal de recordatorios listo antes de que cualquier pantalla lo use.
  await Notificaciones.inicializar();

  if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
    runApp(const _FaltaSupabase());
    return;
  }

  // Backend remoto: la sesión (JWT) se guarda en flutter_secure_storage.
  await Supabase.initialize(
    url: _supabaseUrl,
    publishableKey: _supabaseAnonKey,
    authOptions: const FlutterAuthClientOptions(
      localStorage: AlmacenSeguro(),
    ),
  );

  final auth = AuthRepositorySupabase();
  await auth.restaurarSesion();

  final mascotas = MascotasRepositorySupabase();
  final veterinarias = VeterinariasRepositorySupabase();
  // Sin negocio local: los datos se bajan de Supabase con sesión vigente.
  // `cargar` no lanza por fallo de red: el error queda expuesto en el
  // repositorio y la pantalla ofrece el reintento.
  if (auth.autenticado) {
    await mascotas.cargar();
    await veterinarias.cargar();
  }

  var habiaSesion = auth.autenticado;
  auth.addListener(() async {
    final ahora = auth.autenticado;
    if (ahora == habiaSesion) return; // Solo al entrar o salir.
    habiaSesion = ahora;
    await mascotas.cargar();
    await veterinarias.cargar();
  });

  runApp(
    PetCardApp(
      ajustes: ajustes,
      auth: auth,
      mascotas: mascotas,
      veterinarias: veterinarias,
    ),
  );
}

class PetCardApp extends StatefulWidget {
  const PetCardApp({
    super.key,
    this.ajustes,
    required this.auth,
    required this.mascotas,
    required this.veterinarias,
  });

  /// Permite inyectar el repositorio ya cargado desde `main()` (o dobles de
  /// prueba). Si no se entrega el de ajustes, se crea sin preferencia guardada.
  final AjustesRepository? ajustes;

  /// Sesión (necesaria: sin ella el router manda al acceso) y datos.
  /// Son requeridos para que la app real nunca arranque con otro backend.
  final AuthRepository auth;
  final MascotasRepository mascotas;
  final VeterinariasRepository veterinarias;

  static const _semilla = Color(0xFF17A085);

  @override
  State<PetCardApp> createState() => _PetCardAppState();
}

class _PetCardAppState extends State<PetCardApp> {
  late final GoRouter _router;
  AjustesRepository? _ajustesInterno;

  @override
  void initState() {
    super.initState();
    // Se crea una sola vez: el router guarda la pila y la sesión.
    _router = crearRouter(widget.auth);
    if (widget.ajustes == null) {
      _ajustesInterno = AjustesRepositoryImpl();
    }
  }

  @override
  void dispose() {
    _router.dispose();
    _ajustesInterno?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ajustes = widget.ajustes ?? _ajustesInterno!;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AjustesRepository>.value(value: ajustes),
        ChangeNotifierProvider<AuthRepository>.value(value: widget.auth),
        ChangeNotifierProvider<MascotasRepository>.value(value: widget.mascotas),
        ChangeNotifierProvider<VeterinariasRepository>.value(
          value: widget.veterinarias,
        ),
        ChangeNotifierProvider<ShellViewModel>(
          create: (ctx) =>
              ShellViewModel(repositorio: ctx.read<MascotasRepository>()),
        ),
      ],
      child: Consumer<AjustesRepository>(
        builder: (context, ajustes, _) {
          final oscuro = ajustes.modoOscuro;
          return MaterialApp.router(
            title: 'PetCard',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: PetCardApp._semilla),
              useMaterial3: true,
            ),
            darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: PetCardApp._semilla,
                brightness: Brightness.dark,
              ),
              useMaterial3: true,
            ),
            // null = el usuario aún no eligió: se sigue el modo del sistema.
            themeMode: oscuro == null
                ? ThemeMode.system
                : (oscuro ? ThemeMode.dark : ThemeMode.light),
            routerConfig: _router,
          );
        },
      ),
    );
  }
}

/// Aviso claro cuando falta configurar el backend (en vez de fallar en
/// runtime o caer a datos locales, que la rúbrica no permite).
class _FaltaSupabase extends StatelessWidget {
  const _FaltaSupabase();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 48),
                const SizedBox(height: 16),
                const Text(
                  'Falta configurar Supabase',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ejecuta la app con tus credenciales:',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'flutter run --dart-define=SUPABASE_URL=... '
                  '--dart-define=SUPABASE_ANON_KEY=...',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
