import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:petcard/features/auth/data/auth_repository.dart';
import 'package:petcard/features/auth/presentation/ingreso_page.dart';
import 'package:petcard/features/auth/presentation/registro_page.dart';
import 'package:petcard/main.dart';
import 'package:petcard/shell/petcard_bottom_bar.dart';
import 'package:petcard/shell/rutas.dart';
import 'package:petcard/shell/router.dart';

import 'auth_falso.dart';
import 'mascotas_repository_impl.dart';
import 'veterinarias_repository_impl.dart';

void main() {
  /// App con auth inyectada y datos en memoria (Supabase en producción).
  Widget app(AuthRepositoryFalso auth) => PetCardApp(
    auth: auth,
    mascotas: MascotasRepositoryImpl(),
    veterinarias: VeterinariasRepositoryImpl(),
  );

  Finder enAppBar(String texto) =>
      find.descendant(of: find.byType(AppBar), matching: find.text(texto));

  /// Escribe en los campos de [pagina], acotando el buscador para no pisar
  /// los de la pantalla que queda debajo en la pila.
  Future<void> escribirCampos(
    WidgetTester tester,
    Type pagina,
    Map<int, String> campos,
  ) async {
    final buscador = find.descendant(
      of: find.byType(pagina),
      matching: find.byType(TextFormField),
    );
    for (final entry in campos.entries) {
      await tester.enterText(buscador.at(entry.key), entry.value);
    }
    // enterText no repinta: sin este pump el botón que se toca aún tiene el
    // estado anterior (onPressed null) y el tap no hace nada.
    await tester.pumpAndSettle();
  }

  testWidgets('sin sesión arranca en Iniciar Sesión (ruta protegida)', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app(AuthRepositoryFalso(autenticado: false)));

    expect(enAppBar('Iniciar Sesión'), findsOneWidget);
    expect(find.text('Inicia sesión para continuar'), findsOneWidget);
    // Sin sesión no hay shell: ni AppBar de la app ni barra de pestañas.
    expect(find.byType(PetCardBottomBar), findsNothing);
  });

  testWidgets('cualquier ruta protegida sin sesión manda al acceso', (
    WidgetTester tester,
  ) async {
    final auth = AuthRepositoryFalso(autenticado: false);
    final router = crearRouter(auth);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider<AuthRepository>.value(value: auth)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    // La app arranca en /inicio y la guarda la manda al acceso.
    expect(router.state.matchedLocation, Rutas.ingreso);

    for (final rutaProtegida in [
      Rutas.mascotas,
      Rutas.eventosPendientes,
      Rutas.calendario,
      Rutas.configuracion,
      Rutas.perfilMascota(7),
    ]) {
      router.go(rutaProtegida);
      await tester.pumpAndSettle();
      expect(
        router.state.matchedLocation,
        Rutas.ingreso,
        reason: '$rutaProtegida debe estar protegida',
      );
    }

    // El acceso en cambio se puede ver.
    router.go(Rutas.ingreso);
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, Rutas.ingreso);
    expect(enAppBar('Iniciar Sesión'), findsOneWidget);
  });

  testWidgets('contraseña incorrecta muestra el error y no entra', (
    WidgetTester tester,
  ) async {
    final auth = AuthRepositoryFalso(autenticado: false);
    await tester.pumpWidget(app(auth));
    // El formulario se asienta (redirección del guard + primer build) antes
    // de escribir: sin esto el botón aún no está sincronizado.
    await tester.pumpAndSettle();

    await escribirCampos(tester, IngresoPage, {
      0: 'alguien@petcard.app',
      1: 'mala12',
    });
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar Sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Email o contraseña incorrectos.'), findsOneWidget);
    expect(enAppBar('Iniciar Sesión'), findsOneWidget);
    expect(auth.autenticado, isFalse);
  });

  testWidgets('credenciales válidas entran a la app', (
    WidgetTester tester,
  ) async {
    final auth = AuthRepositoryFalso(autenticado: false);
    await tester.pumpWidget(app(auth));
    await tester.pumpAndSettle();

    await escribirCampos(tester, IngresoPage, {
      0: 'alguien@petcard.app',
      1: 'secreta',
    });
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar Sesión'));
    await tester.pumpAndSettle();

    expect(enAppBar('PetCard'), findsOneWidget);
    expect(find.byType(PetCardBottomBar), findsOneWidget);
    expect(auth.sesion?.email, 'alguien@petcard.app');
  });

  testWidgets('crear cuenta entra a la app y cerrar sesión vuelve al acceso', (
    WidgetTester tester,
  ) async {
    final auth = AuthRepositoryFalso(autenticado: false);
    await tester.pumpWidget(app(auth));
    await tester.pumpAndSettle();

    await tester.tap(find.text('¿No tienes cuenta? Regístrate'));
    await tester.pumpAndSettle();
    expect(enAppBar('Crear Cuenta'), findsOneWidget);

    await escribirCampos(tester, RegistroPage, {
      0: 'Rion',
      1: 'rion@petcard.app',
      2: 'secreta',
      3: 'secreta',
    });
    await tester.tap(find.widgetWithText(FilledButton, 'Crear Cuenta'));
    await tester.pumpAndSettle();

    expect(enAppBar('PetCard'), findsOneWidget);
    expect(auth.sesion?.nombre, 'Rion');

    // Cerrar sesión desde Configuración: la guarda redirige al acceso.
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(enAppBar('Configuración'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar Sesión'));
    await tester.pumpAndSettle();

    expect(enAppBar('Iniciar Sesión'), findsOneWidget);
    expect(find.byType(PetCardBottomBar), findsNothing);
    expect(auth.sesion, isNull);
  });

  testWidgets('login muestra errores inline y no llama al repositorio', (
    WidgetTester tester,
  ) async {
    final auth = AuthRepositoryFalso(autenticado: false);
    await tester.pumpWidget(app(auth));
    await tester.pumpAndSettle();

    await escribirCampos(tester, IngresoPage, {0: 'no-es-email', 1: '123'});
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar Sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Ingresa un email válido.'), findsOneWidget);
    expect(
      find.text('La contraseña debe tener al menos 6 caracteres.'),
      findsOneWidget,
    );
    expect(auth.autenticado, isFalse);
  });

  testWidgets(
    'registro muestra errores inline de email, contraseña y confirmación',
    (WidgetTester tester) async {
      final auth = AuthRepositoryFalso(autenticado: false);
      await tester.pumpWidget(app(auth));
      await tester.pumpAndSettle();

      await tester.tap(find.text('¿No tienes cuenta? Regístrate'));
      await tester.pumpAndSettle();
      expect(enAppBar('Crear Cuenta'), findsOneWidget);

      await escribirCampos(tester, RegistroPage, {
        0: 'Rion',
        1: 'rion-sin-arroba',
        2: '123',
        3: '456',
      });
      await tester.tap(find.widgetWithText(FilledButton, 'Crear Cuenta'));
      await tester.pumpAndSettle();

      expect(find.text('Ingresa un email válido.'), findsOneWidget);
      expect(
        find.text('La contraseña debe tener al menos 6 caracteres.'),
        findsOneWidget,
      );
      expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
      expect(auth.autenticado, isFalse);
    },
  );
}
