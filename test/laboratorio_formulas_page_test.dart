import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_blocks.dart';
import 'package:vtablasppl/logic/vtp_formula_repository.dart';
import 'package:vtablasppl/logic/vtp_language.dart';
import 'package:vtablasppl/logic/vtp_service.dart';
import 'package:vtablasppl/ui/laboratorio_formulas_page.dart';
import 'package:vtablasppl/ui/widgets/vtp_blocks_ui.dart';

void main() {
  Finder enchufeFiltro() => find.byKey(const ValueKey('enchufe-filtro'));

  Future<void> preparar(
    WidgetTester tester, {
    VtpEjecucionVisual Function(
      VtpBloqueVisual condicion,
      List<VtpBloqueAccion> acciones,
    )?
    ejecutar,
    VtpRepositorioFormulas? repositorio,
  }) async {
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LaboratorioFormulasPage(
            ejecutar: ejecutar,
            repositorio: repositorio,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Arrastre largo: mantiene pulsado, viaja hasta el destino y suelta.
  Future<void> arrastrar(
    WidgetTester tester,
    Finder desde,
    Finder hasta, {
    Offset ajuste = Offset.zero,
  }) async {
    final origen = tester.getCenter(desde);
    final gesto = await tester.startGesture(origen);
    await tester.pump(const Duration(milliseconds: 700));
    final destino = tester.getCenter(hasta) + ajuste;
    final trayecto = destino - origen;
    await gesto.moveBy(trayecto * 0.5);
    await tester.pump();
    await gesto.moveBy(trayecto * 0.5);
    await tester.pump();
    await gesto.up();
    await tester.pumpAndSettle();
  }

  Future<void> validar(WidgetTester tester) async {
    final boton = find.byKey(const ValueKey('validar-formula'));
    await tester.ensureVisible(boton);
    await tester.pumpAndSettle();
    await tester.tap(boton);
    await tester.pumpAndSettle();
  }

  testWidgets('la rejilla selecciona varias casillas y añade fila', (
    tester,
  ) async {
    await preparar(tester);

    await tester.tap(find.byKey(const ValueKey('celda-A1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('celda-B2')));
    await tester.pump();

    expect(find.text('Patrón: A1, B2'), findsOneWidget);
    expect(find.byKey(const ValueKey('chip-casilla-A1')), findsOneWidget);
    expect(find.byKey(const ValueKey('chip-casilla-B2')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('agregar-fila')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('celda-A3')), findsOneWidget);
    expect(find.text('Patrón: A1, B2'), findsOneWidget);
  });

  testWidgets('arrastra una casilla de la rejilla al enchufe del filtro', (
    tester,
  ) async {
    await preparar(tester);

    await arrastrar(
      tester,
      find.byKey(const ValueKey('celda-A1')),
      enchufeFiltro(),
    );

    final bloque = find.descendant(
      of: enchufeFiltro(),
      matching: find.text('A1'),
    );
    expect(bloque, findsOneWidget);
    expect(find.text('Patrón: A1'), findsOneWidget);

    await validar(tester);
    expect(
      find.text('Bloques compilados correctamente. La fórmula no se ejecutó.'),
      findsOneWidget,
    );
  });

  testWidgets('la rejilla se esconde para dar paso a la mesa', (tester) async {
    await preparar(tester);

    await tester.tap(find.byKey(const ValueKey('alternar-rejilla')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('celda-A1')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('alternar-rejilla')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('celda-A1')), findsOneWidget);
  });

  testWidgets('arrastra una plantilla de la paleta y rellena los huecos', (
    tester,
  ) async {
    await preparar(tester);
    // La categoría activa por defecto es Lógica: contiene el bloque «≥».
    await arrastrar(tester, find.text('≥').first, enchufeFiltro());

    final huecos = find.descendant(
      of: enchufeFiltro(),
      matching: find.byType(EnchufeVtp),
    );
    expect(huecos, findsNWidgets(2)); // los dos huecos del bloque «≥».

    await arrastrar(
      tester,
      find.byKey(const ValueKey('celda-A1')),
      huecos.at(0),
    );
    await arrastrar(
      tester,
      find.byKey(const ValueKey('celda-B2')),
      huecos.at(1),
    );

    expect(
      find.descendant(of: enchufeFiltro(), matching: find.text('A1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: enchufeFiltro(), matching: find.text('B2')),
      findsOneWidget,
    );

    await validar(tester);
    expect(
      find.text('Bloques compilados correctamente. La fórmula no se ejecutó.'),
      findsOneWidget,
    );
  });

  testWidgets('valida con errores cuando el filtro tiene huecos sin llenar', (
    tester,
  ) async {
    await preparar(tester);

    await arrastrar(tester, find.text('≥').first, enchufeFiltro());
    await validar(tester);

    final estado = find.textContaining('tiene un hueco sin llenar');
    await tester.ensureVisible(estado);
    expect(estado, findsOneWidget);
  });

  testWidgets('toca un hueco vacío y crea el bloque con la hoja rápida', (
    tester,
  ) async {
    await preparar(tester);

    await tester.tap(enchufeFiltro());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ficha-rapida-≥')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: enchufeFiltro(), matching: find.text('≥')),
      findsOneWidget,
    );
  });

  testWidgets('ejecuta la fórmula sobre apariciones reales y acepta', (
    tester,
  ) async {
    // A1 guarda fijos de dos cifras; el primer dígito (A1.1) sí es numérico.
    final apariciones = <VtpContexto>[
      VtpContexto(casillas: <String, VtpValor>{'A1': VtpValor.fijo('52')}),
      VtpContexto(casillas: <String, VtpValor>{'A1': VtpValor.fijo('07')}),
    ];
    await preparar(
      tester,
      ejecutar: (condicion, acciones) =>
          const VtpServicioEjecucionVisual().ejecutar(
            condicion: condicion,
            acciones: acciones,
            apariciones: apariciones,
          ),
    );

    // Filtro: primer dígito de A1 ≥ 1 (52 pasa, 07 no).
    await arrastrar(tester, find.text('≥').first, enchufeFiltro());
    final huecos = find.descendant(
      of: enchufeFiltro(),
      matching: find.byType(EnchufeVtp),
    );
    await arrastrar(
      tester,
      find.byKey(const ValueKey('celda-A1')),
      huecos.at(0),
    );

    // El bloque A1 pasa a leer su primer dígito.
    await tester.tap(
      find.descendant(of: enchufeFiltro(), matching: find.text('A1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('A1.1'));
    await tester.pumpAndSettle();

    // El hueco derecho recibe un Número (vale 1 por defecto).
    await tester.tap(huecos.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ficha-rapida-Número')));
    await tester.pumpAndSettle();

    await validar(tester);
    expect(
      find.textContaining(
        'Ejecución completada: 1 aceptadas, 1 rechazadas y 0 con error.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('la papelera elimina un bloque del filtro', (tester) async {
    await preparar(tester);

    await arrastrar(
      tester,
      find.byKey(const ValueKey('celda-A1')),
      enchufeFiltro(),
    );
    expect(
      find.descendant(of: enchufeFiltro(), matching: find.text('A1')),
      findsOneWidget,
    );

    await arrastrar(
      tester,
      find.descendant(of: enchufeFiltro(), matching: find.text('A1')),
      find.byKey(const ValueKey('papelera')),
    );

    expect(
      find.descendant(of: enchufeFiltro(), matching: find.byType(HuecoEnchufe)),
      findsOneWidget,
    );
  });

  testWidgets('arrastra una casilla a las acciones y crea un Marcar', (
    tester,
  ) async {
    await preparar(tester);

    await arrastrar(
      tester,
      find.byKey(const ValueKey('celda-B2')),
      find.byKey(const ValueKey('zona-acciones')),
    );

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pila-acciones')),
        matching: find.text('marcar'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pila-acciones')),
        matching: find.text('B2'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('hueco-acciones-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('hueco-acciones-1')), findsOneWidget);
  });

  testWidgets('arrastra Marcar desde la paleta hasta la pila de acciones', (
    tester,
  ) async {
    await preparar(tester);

    final pestana = find.byKey(const ValueKey('paleta-tab-acciones'));
    await tester.ensureVisible(pestana);
    await tester.pumpAndSettle();
    await tester.tap(pestana);
    await tester.pumpAndSettle();

    await arrastrar(
      tester,
      find.text('Marcar casilla'),
      find.byKey(const ValueKey('zona-acciones')),
    );

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pila-acciones')),
        matching: find.text('marcar'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pila-acciones')),
        matching: find.text('A1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('guarda y recupera una fórmula del nuevo formato', (
    tester,
  ) async {
    final repositorio = _RepositorioFormulasMemoria();
    await preparar(tester, repositorio: repositorio);

    await arrastrar(
      tester,
      find.byKey(const ValueKey('celda-A1')),
      enchufeFiltro(),
    );

    await tester.tap(find.byKey(const ValueKey('guardar-formula')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('nombre-formula-input')),
      'Mi primera fórmula',
    );
    await tester.tap(find.byKey(const ValueKey('confirmar-guardar-formula')));
    await tester.pumpAndSettle();

    // Se elimina el bloque arrastrándolo a la papelera.
    await arrastrar(
      tester,
      find.descendant(of: enchufeFiltro(), matching: find.text('A1')),
      find.byKey(const ValueKey('papelera')),
    );
    expect(
      find.descendant(of: enchufeFiltro(), matching: find.text('A1')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('cargar-formula')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('formula-guardada-Mi primera fórmula')),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: enchufeFiltro(), matching: find.text('A1')),
      findsOneWidget,
    );
    expect(find.text('Mi primera fórmula'), findsOneWidget);
  });

  testWidgets('abre una fórmula del editor anterior y la convierte', (
    tester,
  ) async {
    final repositorio = _RepositorioFormulasMemoria()
      ..escribirLegada(<String, dynamic>{
        'cantidadFilas': 3,
        'casillaSeleccionada': 'A1',
        'bloques': <dynamic>[
          <String, dynamic>{
            'id': 'b1',
            'tipo': 'referencia',
            'nombre': 'Referencia',
            'parametro': 'A2',
          },
          <String, dynamic>{
            'id': 'b2',
            'tipo': 'comparacion',
            'nombre': 'Comparación',
            'parametro': '>=',
          },
          <String, dynamic>{
            'id': 'b3',
            'tipo': 'numero',
            'nombre': 'Número',
            'parametro': '10',
          },
        ],
      });
    await preparar(tester, repositorio: repositorio);

    await tester.tap(find.byKey(const ValueKey('cargar-formula')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('formula-guardada-Legada')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: enchufeFiltro(), matching: find.text('≥')),
      findsOneWidget,
    );
    expect(find.text('Patrón: A1'), findsOneWidget);
    expect(find.textContaining('convertida al nuevo editor'), findsOneWidget);
  });

  testWidgets('la bandeja recibe bloques apartados del filtro', (tester) async {
    await preparar(tester);

    await arrastrar(
      tester,
      find.byKey(const ValueKey('celda-A1')),
      enchufeFiltro(),
    );
    await arrastrar(
      tester,
      find.descendant(of: enchufeFiltro(), matching: find.text('A1')),
      find.byKey(const ValueKey('zona-bandeja')),
    );

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('zona-bandeja')),
        matching: find.text('A1'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: enchufeFiltro(), matching: find.byType(HuecoEnchufe)),
      findsOneWidget,
    );
  });
}

class _RepositorioFormulasMemoria extends VtpRepositorioFormulas {
  final Map<String, VtpFormulaGuardada> _formulas =
      <String, VtpFormulaGuardada>{};

  void escribirLegada(Map<String, dynamic> contenido) {
    _formulas['Legada'] = VtpFormulaGuardada(
      nombre: 'Legada',
      actualizada: DateTime(2026, 1, 1),
      contenido: contenido,
    );
  }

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
