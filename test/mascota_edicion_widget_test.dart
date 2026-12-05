import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcard/features/mascotas/domain/mascota.dart';
import 'package:petcard/main.dart';

import 'auth_falso.dart';
import 'mascotas_repository_impl.dart';
import 'veterinarias_repository_impl.dart';

void main() {
  testWidgets('perfil → lápiz → formulario precargado → guarda cambios',
      (WidgetTester tester) async {
    final repo = MascotasRepositoryImpl();
    final id = await repo.guardarMascota(
      const Mascota(
        nombre: 'Max',
        especie: 'Perro',
        raza: 'Criollo',
        ageMonths: 26,
        pesoKg: 4.5,
      ),
    );

    await tester.pumpWidget(
      PetCardApp(
        auth: AuthRepositoryFalso(autenticado: true),
        mascotas: repo,
        veterinarias: VeterinariasRepositoryImpl(),
      ),
    );
    await tester.pumpAndSettle();

    // Abrir el perfil desde la lista.
    await tester.tap(find.text('Mascotas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Max'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil de Mascota'), findsOneWidget);
    expect(find.text('Criollo • 2 años y 2 meses'), findsOneWidget);

    // El AppBar del perfil tiene el lápiz de edición.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Editar Mascota'), findsOneWidget);

    // El formulario reutilizado llega precargado.
    final campos = find.byType(TextFormField);
    expect(
      tester.widget<TextFormField>(campos.at(0)).controller?.text,
      'Max',
    );
    expect(
      tester.widget<TextFormField>(campos.at(3)).controller?.text,
      '2',
    );
    expect(
      tester.widget<TextFormField>(campos.at(4)).controller?.text,
      '2',
    );

    await tester.enterText(campos.at(0), 'Max II');
    await tester.enterText(campos.at(3), '3');
    await tester.enterText(campos.at(4), '1');
    await tester.enterText(campos.at(5), '6,5');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Listo ✓'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listo ✓'));
    await tester.pumpAndSettle();

    // Vuelve al perfil ya actualizado y el repositorio refleja los cambios.
    expect(find.text('Perfil de Mascota'), findsOneWidget);
    expect(find.text('Max II'), findsOneWidget);
    expect(find.text('Criollo • 3 años y 1 mes'), findsOneWidget);
    expect(find.text('Mascota actualizada correctamente.'), findsOneWidget);

    final actualizada = repo.mascotaPorId(id)!;
    expect(actualizada.nombre, 'Max II');
    expect(actualizada.ageMonths, 37);
    expect(actualizada.pesoKg, 6.5);
  });
}
