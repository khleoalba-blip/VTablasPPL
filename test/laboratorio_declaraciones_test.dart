// La mesa del laboratorio con declaraciones, variables y varias filas de
// condiciones: cómo se arma por arrastre y cómo avisa el análisis.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/laboratorio_formulas_page.dart';
import 'package:vtablasppl/ui/widgets/vtp_blocks_ui.dart';

class _RepoFalso extends Repositorio {
  @override
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async =>
      <Sorteo>[];
  @override
  Future<List<ReglaColor>> cargarReglas() async => <ReglaColor>[];
  @override
  Future<void> guardarDatos(List<Sorteo> datos) async {}
  @override
  Future<void> guardarReglas(List<ReglaColor> reglas) async {}
  @override
  Future<List<PrediccionGuardada>> cargarHistorial() async =>
      <PrediccionGuardada>[];
  @override
  Future<void> guardarHistorial(List<PrediccionGuardada> h) async {}
  @override
  Future<Map<String, dynamic>?> cargarFiltros() async => null;
  @override
  Future<void> guardarFiltros(Map<String, dynamic> d) async {}
  @override
  Future<PagoBanca?> cargarPago() async => null;
  @override
  Future<void> guardarPago(PagoBanca p) async {}
}

Future<void> _arrastrar(
  WidgetTester tester,
  Finder desde,
  Finder hasta,
) async {
  final origen = tester.getCenter(desde);
  final gesto = await tester.startGesture(origen);
  await tester.pump(const Duration(milliseconds: 700));
  final destino = tester.getCenter(hasta);
  final trayecto = destino - origen;
  await gesto.moveBy(trayecto * 0.5);
  await tester.pump();
  await gesto.moveBy(trayecto * 0.5);
  await tester.pump();
  await gesto.up();
  await tester.pumpAndSettle();
}

Future<void> _montar(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final estado = AppState(_RepoFalso());
  await estado.init();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: LaboratorioFormulasPage(state: estado),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  Finder enchufeFiltro() => find.byKey(const ValueKey('enchufe-filtro'));
  Finder enchufeAgregar() =>
      find.byKey(const ValueKey('enchufe-agregar-condicion'));

  testWidgets('declara una variable y la usa desde la paleta', (tester) async {
    await _montar(tester);

    // La pila de declaraciones arranca vacía.
    expect(find.byKey(const ValueKey('zona-declaraciones')), findsOneWidget);

    // Declarar: categoría Declarar de la paleta y arrastrar la plantilla.
    await tester.tap(find.byKey(const ValueKey('paleta-tab-declaraciones')));
    await tester.pumpAndSettle();
    await _arrastrar(
      tester,
      find.text('Definir variable'),
      find.byKey(const ValueKey('zona-declaraciones')),
    );
    expect(find.byKey(const ValueKey('pila-declaraciones')), findsOneWidget);
    // «definir» aparece dos veces: el bloque en la pila y la vista previa de
    // la plantilla en la paleta (pestaña Declarar abierta).
    expect(find.text('definir'), findsWidgets);

    // Renombrar la variable: tocar su ficha de nombre dentro de la pila.
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('pila-declaraciones')),
        matching: find.text('x'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('nombre-variable-input')),
      'suma',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('suma'), findsWidgets);

    // La variable aparece en la categoría Variables de la paleta.
    await tester.tap(find.byKey(const ValueKey('paleta-tab-variables')));
    await tester.pumpAndSettle();
    expect(find.text('suma'), findsWidgets);

    // Condición: la variable comparada con un número.
    await tester.tap(enchufeFiltro());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ficha-rapida-≥')));
    await tester.pumpAndSettle();
    final huecos =
        find.descendant(of: enchufeFiltro(), matching: find.byType(EnchufeVtp));
    await tester.tap(huecos.first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ficha-rapida-suma')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: enchufeFiltro(), matching: find.text('suma')),
      findsOneWidget,
    );
  });

  testWidgets('varias condiciones unidas por y / o', (tester) async {
    await _montar(tester);

    // Primera condición con la hoja rápida.
    await tester.tap(enchufeFiltro());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ficha-rapida-≥')));
    await tester.pumpAndSettle();

    // Segunda condición: el enchufe de agregar abre la hoja rápida.
    await tester.tap(enchufeAgregar());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ficha-rapida-≥')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('enchufe-condicion-1')),
        matching: find.text('≥'),
      ),
      findsOneWidget,
    );

    // El conector arranca en y y alterna a o al tocarlo.
    expect(find.byKey(const ValueKey('conector-0')), findsOneWidget);
    expect(find.text('y (todas)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('conector-0')));
    await tester.pumpAndSettle();
    expect(find.text('o (alguna)'), findsOneWidget);

    // Validar avisa de los huecos sin llenar de ambas filas.
    await tester.tap(find.byKey(const ValueKey('validar-formula')));
    await tester.pumpAndSettle();
    expect(find.textContaining('hueco sin llenar'), findsOneWidget);
  });
}
