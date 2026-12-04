import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:petcard/main.dart';
import 'package:petcard/shell/petcard_bottom_bar.dart';
import 'package:petcard/shell/petcard_shell.dart';

import 'auth_falso.dart';
import 'mascotas_repository_impl.dart';
import 'veterinarias_repository_impl.dart';

/// Pruebas del diseño adaptable (umbral de 900 dp en `shared/adaptable.dart`).
///
/// Las demás pruebas corren con la superficie por defecto (800×600, por
/// debajo del umbral); aquí se ensancha la vista para ejercitar el otro
/// camino: contenido centrado/acotado y disposición en dos columnas (la
/// navegación siempre es la barra de pestañas inferior).
void main() {
  /// App con sesión iniciada y datos en memoria, como en `widget_test.dart`.
  Widget app() => PetCardApp(
        auth: AuthRepositoryFalso(autenticado: true),
        mascotas: MascotasRepositoryImpl(),
        veterinarias: VeterinariasRepositoryImpl(),
      );

  /// Superficie ancha (≥ 900 dp) solo durante el test; se restaura al salir.
  void hacerAncha(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('pantalla ancha: conserva la barra de pestañas inferior',
      (WidgetTester tester) async {
    hacerAncha(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.byType(PetCardBottomBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    for (final destino in destinosPrincipales) {
      expect(
        find.descendant(
          of: find.byType(PetCardBottomBar),
          matching: find.text(destino.etiqueta),
        ),
        findsOneWidget,
      );
    }
    // El AppBar se conserva junto al contenido.
    expect(find.descendant(
      of: find.byType(AppBar),
      matching: find.text('PetCard'),
    ), findsOneWidget);
  });

  testWidgets('pantalla estrecha: se conserva la barra de pestañas inferior',
      (WidgetTester tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.byType(PetCardBottomBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('Inicio pone próximos e historial en dos columnas si es ancho',
      (WidgetTester tester) async {
    hacerAncha(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    final proximos = tester.getTopLeft(find.text('Próximos Eventos de Salud'));
    final historial = tester.getTopLeft(find.text('Historial Reciente'));

    // En dos columnas el historial queda a la derecha (en estrecha, debajo
    // y con el mismo margen izquierdo).
    expect(historial.dx, greaterThan(proximos.dx));
    expect((historial.dy - proximos.dy).abs(), lessThan(80));
  });

  testWidgets('Calendario separa la grilla y los eventos del día en dos columnas',
      (WidgetTester tester) async {
    hacerAncha(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calendario'));
    await tester.pumpAndSettle();

    final grilla = tester.getTopLeft(find.text('Do'));
    final eventos = tester.getTopLeft(find.textContaining('Eventos para hoy'));

    expect(eventos.dx, greaterThan(grilla.dx));
  });
}
