import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcard/features/mascotas/domain/evento.dart';
import 'package:petcard/main.dart';
import 'package:petcard/shared/fechas.dart';

import 'auth_falso.dart';
import 'mascotas_repository_impl.dart';
import 'veterinarias_repository_impl.dart';

void main() {
  /// App con sesión iniciada y datos en memoria (en producción los aporta
  /// Supabase), igual que en los demás tests de widgets.
  Widget app() => PetCardApp(
        auth: AuthRepositoryFalso(autenticado: true),
        mascotas: MascotasRepositoryImpl(),
        veterinarias: VeterinariasRepositoryImpl(),
      );

  Finder enAppBar(String texto) => find.descendant(
        of: find.byType(AppBar),
        matching: find.text(texto),
      );

  Future<void> tapListo(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Listo ✓'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listo ✓'));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'consulta veterinarias, las agrega y las asocia a un evento nuevo',
      (WidgetTester tester) async {
    await tester.pumpWidget(app());

    // --- Consulta de la 2da entidad maestra (FAB → menú → veterinaria) ---
    await tester.tap(find.text('Salud'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nueva veterinaria'));
    await tester.pumpAndSettle();
    expect(enAppBar('Veterinarias'), findsOneWidget);
    expect(
      find.text('Aún no hay veterinarias registradas. Crea una con el botón +.'),
      findsOneWidget,
    );

    // --- Alta desde el formulario del FAB ---
    await tester.tap(find.byTooltip('Agregar veterinaria'));
    await tester.pumpAndSettle();

    // Validación: sin nombre no guarda.
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('El nombre es obligatorio.'), findsWidgets);

    await tester.enterText(find.byType(TextFormField).at(0), 'Clínica Central');
    await tester.enterText(find.byType(TextFormField).at(1), '0987654321');
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(enAppBar('Veterinarias'), findsOneWidget);
    expect(find.text('Clínica Central'), findsOneWidget);
    expect(find.text('0987654321'), findsOneWidget);

    // --- Volver a Salud y crear una mascota para el evento ---
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mascotas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar Mascota'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Max');
    await tester.enterText(find.byType(TextFormField).at(1), 'Perro');
    await tester.enterText(find.byType(TextFormField).at(3), '3');
    await tester.enterText(find.byType(TextFormField).at(5), '4.5');
    await tapListo(tester);

    // El SnackBar de éxito tapa el FAB de Salud unos segundos: se deja cerrar.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // --- El evento (entidad transaccional) se relaciona con ambas ---
    await tester.tap(find.text('Salud'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuevo evento'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Max (Perro)').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Control anual');
    await tester.tap(find.byType(DropdownButton<TipoEvento>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Control veterinario').last);
    await tester.pumpAndSettle();

    // Elegir la veterinaria en el segundo dropdown de la entidad.
    // Mientras no haya veterinaria, el formulario ofrece el campo libre.
    expect(find.text('Lugar / Clínica (opcional)'), findsOneWidget);
    final dropdownsVet = find.byType(DropdownButton<int>);
    await tester.ensureVisible(dropdownsVet.last);
    await tester.pumpAndSettle();
    await tester.tap(dropdownsVet.last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clínica Central').last);
    await tester.pumpAndSettle();

    // Con la veterinaria elegida el campo "Lugar" se acopla: desaparece y
    // un aviso indica que el lugar lo define la entidad relacionada.
    expect(find.text('Lugar / Clínica (opcional)'), findsNothing);
    expect(
      find.text('El lugar lo define la veterinaria elegida.'),
      findsOneWidget,
    );

    await tapListo(tester);

    // La fila del evento muestra la veterinaria relacionada.
    expect(enAppBar('Evento de Salud'), findsOneWidget);
    expect(find.text('Control anual'), findsOneWidget);
    expect(find.text('Clínica Central'), findsOneWidget);
    expect(
      find.text('Max • Control veterinario ${formatearFecha(hoyInicio())}'),
      findsOneWidget,
    );
  });
}
