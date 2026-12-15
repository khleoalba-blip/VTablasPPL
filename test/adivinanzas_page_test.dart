import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/charadas.dart';
import 'package:vtablasppl/ui/adivinanzas_page.dart';
import 'package:vtablasppl/ui/theme.dart';

void main() {
  testWidgets('la página de adivinanzas muestra las secciones', (tester) async {
    tester.view.physicalSize = const Size(380, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Precarga los assets fuera del reloj falso del test.
    await tester.runAsync(() => Charadas.extras());

    await tester.pumpWidget(
      MaterialApp(theme: construirTema(), home: const AdivinanzasPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Adivinanza'), findsOneWidget);
    expect(find.text('Pronóstico'), findsOneWidget);
    expect(find.text('Número de la suerte'), findsOneWidget);

    await tester.drag(find.byType(GridView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('La Coti Chiquita'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
