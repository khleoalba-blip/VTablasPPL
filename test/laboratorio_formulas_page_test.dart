import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_formula_repository.dart';
import 'package:vtablasppl/logic/vtp_language.dart';
import 'package:vtablasppl/logic/vtp_service.dart';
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



  testWidgets('guarda y recupera una fórmula desde el editor', (tester) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repositorio = _RepositorioFormulasMemoria();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LaboratorioFormulasPage(repositorio: repositorio),
      ),
    ));

    final numero = find.text('Número').first;
    await tester.ensureVisible(numero);
    await tester.pumpAndSettle();
    await tester.tap(numero);
    await tester.pumpAndSettle();

    final guardar = find.byKey(const ValueKey('guardar-formula'));
    await tester.ensureVisible(guardar);
    await tester.pumpAndSettle();
    await tester.tap(guardar);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('nombre-formula-input')),
      'Mi primera fórmula',
    );
    await tester.tap(find.byKey(const ValueKey('confirmar-guardar-formula')));
    await tester.pumpAndSettle();

    final eliminar = find.byTooltip('Eliminar bloque');
    await tester.ensureVisible(eliminar);
    await tester.pumpAndSettle();
    await tester.tap(eliminar);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('parametro-b1')), findsNothing);

    final abrir = find.byKey(const ValueKey('cargar-formula'));
    await tester.ensureVisible(abrir);
    await tester.pumpAndSettle();
    await tester.tap(abrir);
    await tester.pumpAndSettle();

    final guardada = find.byKey(const ValueKey('formula-guardada-Mi primera fórmula'));
    expect(guardada, findsOneWidget);
    await tester.tap(guardada);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('parametro-b1')), findsOneWidget);
    expect(find.text('numero · 1'), findsOneWidget);
  });

  testWidgets('ejecuta contarVerdaderos sobre una repetición del índice', (tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: LaboratorioFormulasPage(
        ejecutar: (condicion, acciones) =>
            const VtpServicioEjecucionVisual().ejecutar(
          condicion: condicion,
          acciones: acciones,
          apariciones: [VtpContexto(casillas: const {})],
        ),
      ),
    )));

    Future<void> insertar(String nombre) async {
      final chip = find.text(nombre).first;
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    await insertar('Función');
    final editarFuncion = find.byTooltip('Editar parámetros').first;
    await tester.ensureVisible(editarFuncion);
    await tester.pumpAndSettle();
    await tester.tap(editarFuncion);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('parametro-bloque')),
      'contarVerdaderos',
    );
    await tester.tap(find.text('Guardar').last);
    await tester.pumpAndSettle();

    await insertar('Repetir');
    final indice = find.byKey(const ValueKey('agregar-rama-b2-expresion-indice'));
    await tester.ensureVisible(indice);
    await tester.pumpAndSettle();
    await tester.tap(indice);
    await tester.pumpAndSettle();

    final comparacionRama = find.byKey(
      const ValueKey('agregar-rama-b2-expresion-comparacion'),
    );
    await tester.ensureVisible(comparacionRama);
    await tester.pumpAndSettle();
    await tester.tap(comparacionRama);
    await tester.pumpAndSettle();

    final numeroRama = find.byKey(
      const ValueKey('agregar-rama-b2-expresion-numero'),
    );
    await tester.ensureVisible(numeroRama);
    await tester.pumpAndSettle();
    await tester.tap(numeroRama);
    await tester.pumpAndSettle();

    await insertar('Comparación');
    await insertar('Número');

    final editarNumero = find.byTooltip('Editar parámetros').last;
    await tester.ensureVisible(editarNumero);
    await tester.pumpAndSettle();
    await tester.tap(editarNumero);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('parametro-bloque')),
      '1',
    );
    await tester.tap(find.text('Guardar').last);
    await tester.pumpAndSettle();

    final validar = find.byKey(const ValueKey('validar-formula'));
    await tester.ensureVisible(validar);
    await tester.pumpAndSettle();
    await tester.tap(validar);
    await tester.pumpAndSettle();

    expect(find.textContaining(
      'Ejecución completada: 1 aceptadas, 0 rechazadas y 0 con error.',
    ), findsOneWidget);
  });

}


class _RepositorioFormulasMemoria extends VtpRepositorioFormulas {
  final Map<String, VtpFormulaGuardada> _formulas = {};

  @override
  Future<void> guardar({
    required String nombre,
    required Map<String, dynamic> contenido,
  }) async {
    _formulas[nombre] = VtpFormulaGuardada(
      nombre: nombre,
      actualizada: DateTime.now().toUtc(),
      contenido: Map<String, dynamic>.from(contenido),
    );
  }

  @override
  Future<List<VtpFormulaGuardada>> listar() async =>
      _formulas.values.toList(growable: false);


}
