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
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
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
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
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


  testWidgets('compila varios bloques Calcular con identidades independientes', (tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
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
    await insertar('Comparación');
    await insertar('Número');
    await insertar('Calcular valor');
    await insertar('Calcular valor');

    final editar = find.byTooltip('Editar parámetros').last;
    await tester.ensureVisible(editar);
    await tester.pumpAndSettle();
    await tester.tap(editar);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('parametro-bloque')),
      'total',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final validar = find.byKey(const ValueKey('validar-formula'));
    await tester.ensureVisible(validar);
    await tester.pumpAndSettle();
    await tester.tap(validar);
    await tester.pumpAndSettle();

    expect(find.text(
      'Bloques compilados correctamente. La fórmula no se ejecutó.',
    ), findsOneWidget);
  });

  testWidgets('compila el bloque SI con condición y ramas SI y SI NO', (tester) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: LaboratorioFormulasPage(),
    )));

    Future<void> insertarRama(String rama, String tipo) async {
      final control = find.byKey(ValueKey('agregar-rama-b1-$rama-$tipo'));
      await tester.ensureVisible(control);
      await tester.pumpAndSettle();
      await tester.tap(control);
      await tester.pumpAndSettle();
    }

    final condicion = find.text('Condición SI').first;
    await tester.ensureVisible(condicion);
    await tester.pumpAndSettle();
    await tester.tap(condicion);
    await tester.pumpAndSettle();

    await insertarRama('condicion', 'referencia');
    await insertarRama('condicion', 'comparacion');
    await insertarRama('condicion', 'numero');
    await insertarRama('siVerdadero', 'referencia');
    await insertarRama('siFalso', 'numero');

    final validar = find.byKey(const ValueKey('validar-formula'));
    await tester.ensureVisible(validar);
    await tester.pumpAndSettle();
    await tester.tap(validar);
    await tester.pumpAndSettle();

    expect(find.text(
      'Bloques compilados correctamente. La fórmula no se ejecutó.',
    ), findsOneWidget);
  });


  testWidgets('compila funciones de calendario con el campo fecha', (tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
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

    await insertar('Función');
    await insertar('Dato contexto');
    final editar = find.byTooltip('Editar parámetros').first;
    await tester.ensureVisible(editar);
    await tester.pumpAndSettle();
    await tester.tap(editar);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('parametro-bloque')),
      'diaSemana',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final validar = find.byKey(const ValueKey('validar-formula'));
    await tester.ensureVisible(validar);
    await tester.pumpAndSettle();
    await tester.tap(validar);
    await tester.pumpAndSettle();

    expect(find.text(
      'Bloques compilados correctamente. La fórmula no se ejecutó.',
    ), findsOneWidget);
  });

}
