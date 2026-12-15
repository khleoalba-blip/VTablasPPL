import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/ui/laboratorio_formulas_page.dart';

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

  testWidgets('compila una expresión visual con precedencia y comparación', (tester) async {
    await tester.view.setPhysicalSize(const Size(1000, 1800));
    await tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: LaboratorioFormulasPage(),
    )));

    Future<void> insertar(String nombre) async {
      final chip = find.text(nombre).first;
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    await insertar('Referencia');
    await insertar('Operación');
    await insertar('Número');
    await insertar('Comparación');
    await insertar('Número');

    final validar = find.byKey(const ValueKey('validar-formula'));
    expect(validar, findsOneWidget);
    await tester.ensureVisible(validar);
    await tester.pumpAndSettle();
    await tester.tap(validar);
    await tester.pumpAndSettle();

    final estado = find.byKey(const ValueKey('estado-validacion-formula'));
    await tester.ensureVisible(estado);
    expect(find.text(
      'Bloques compilados correctamente. La fórmula no se ejecutó.',
    ), findsOneWidget);
  });

  testWidgets('informa cuando la expresión termina con un operador', (tester) async {
    await tester.view.setPhysicalSize(const Size(1000, 1800));
    await tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: LaboratorioFormulasPage(),
    )));

    for (final nombre in ['Referencia', 'Operación']) {
      final chip = find.text(nombre).first;
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    final validar = find.byKey(const ValueKey('validar-formula'));
    expect(validar, findsOneWidget);
    await tester.ensureVisible(validar);
    await tester.pumpAndSettle();
    await tester.tap(validar);
    await tester.pumpAndSettle();

    final estado = find.byKey(const ValueKey('estado-validacion-formula'));
    await tester.ensureVisible(estado);
    expect(find.text('Falta un valor después de "+".'), findsOneWidget);
  });

}
