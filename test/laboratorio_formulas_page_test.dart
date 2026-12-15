import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablas_ppl/ui/laboratorio_formulas_page.dart';

void main() {
  testWidgets('seleccionar una casilla conserva su columna y fila', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: LaboratorioFormulasPage(),
    )));

    await tester.tap(find.byKey(const ValueKey('celda-D2')));
    await tester.pump();

    expect(find.text('Casilla seleccionada: D2'), findsOneWidget);
    expect(find.text('D2'), findsOneWidget);
    expect(find.text('A2'), findsNothing);
  });

  testWidgets('añadir fila amplía la rejilla sin cambiar la selección', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: LaboratorioFormulasPage(),
    )));

    await tester.tap(find.byKey(const ValueKey('celda-G2')));
    await tester.pump();
    await tester.tap(find.text('Añadir fila'));
    await tester.pump();

    expect(find.byKey(const ValueKey('celda-A3')), findsOneWidget);
    expect(find.text('Casilla seleccionada: G2'), findsOneWidget);
  });
}
