// El buscador de fórmulas desde la página: armar la condición con bloques,
// dibujar el patrón en la rejilla, elegir filtros y abrir la ventana de
// resultados por rejilla.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/laboratorio_formulas_page.dart';
import 'package:vtablasppl/ui/widgets/vtp_blocks_ui.dart';

String _f(DateTime fecha) =>
    '${fecha.day.toString().padLeft(2, '0')}/'
    '${fecha.month.toString().padLeft(2, '0')}/'
    '${(fecha.year % 100).toString().padLeft(2, '0')}';

List<Sorteo> _serie({int dias = 14}) {
  final salida = <Sorteo>[];
  for (var d = 0; d < dias; d++) {
    final fecha = DateTime(2026, 1, 5 + d);
    for (final turno in const <String>['M', 'E']) {
      final valor = (d * 3 + turno.codeUnitAt(0)) % 100;
      salida.add(
        Sorteo(
          date: _f(fecha),
          state: 'FL',
          draw: turno,
          numbers: '0-0-0',
          fijos: <String>[valor.toString().padLeft(2, '0')],
        ),
      );
    }
  }
  return salida;
}

class _RepoFalso extends Repositorio {
  _RepoFalso(this.sorteos);

  final List<Sorteo> sorteos;

  @override
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async =>
      sorteos;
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

void main() {
  Finder enchufeFiltro() => find.byKey(const ValueKey('enchufe-filtro'));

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

  testWidgets('busca con la fórmula y abre la ventana de resultados', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final estado = AppState(_RepoFalso(_serie()));
    await estado.init();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LaboratorioFormulasPage(state: estado),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Dibuja el patrón: solo el ancla A1.
    await tester.tap(find.byKey(const ValueKey('celda-A1')));
    await tester.pump();

    // Condición: A1.1 ≥ 5. Se arma con la hoja rápida sobre el enchufe.
    await tester.tap(enchufeFiltro());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ficha-rapida-≥')));
    await tester.pumpAndSettle();

    final huecos = find.descendant(
      of: enchufeFiltro(),
      matching: find.byType(EnchufeVtp),
    );
    // Hueco izquierdo: la casilla A1 desde la rejilla.
    await arrastrar(
      tester,
      find.byKey(const ValueKey('celda-A1')),
      huecos.at(0),
    );
    // El bloque A1 pasa a leer su primer dígito.
    await tester.tap(
      find.descendant(of: huecos.at(0), matching: find.text('A1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('A1.1'));
    await tester.pumpAndSettle();

    // Hueco derecho: número 5.
    await tester.tap(huecos.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ficha-rapida-Número')));
    await tester.pumpAndSettle();
    // El número por defecto es 1: se edita a 5.
    await tester.tap(
      find.descendant(of: huecos.at(1), matching: find.text('1')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('parametro-bloque')),
      '5',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    // Abre la hoja de búsqueda y lanza.
    await tester.tap(find.byKey(const ValueKey('ejecutar-busqueda')));
    await tester.pumpAndSettle();
    // La hoja ofrece los turnos de todas las loterías, con la Noche de
    // Georgia incluida aunque la lotería activa sea Florida: cada lotería
    // se busca solo en los turnos que tiene.
    expect(find.text('Noche'), findsOneWidget);
    expect(
      find.textContaining('Sin turnos marcados se buscan todos los turnos'),
      findsOneWidget,
    );
    expect(find.textContaining('Condición:'), findsOneWidget);
    expect(find.text('Mantener aspecto'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('buscar-formula')));
    await tester.pumpAndSettle();

    // La ventana de resultados aparece con sus rejillas.
    expect(find.text('Resultado de la búsqueda'), findsOneWidget);
    // Solo las coincidencias (apariciones aceptadas) se listan.
    expect(find.textContaining('coincidencias halladas'), findsOneWidget);
    expect(find.text('De la más nueva a la más vieja'), findsOneWidget);
    // El dibujo usa solo la fila 1 (Día): la cabecera muestra la rejilla de
    // referencia con UNA banda de turno, como el «Patrón dibujado» de
    // patrones — nunca una banda doble.
    expect(find.text('Día'), findsWidgets);
    expect(find.text('Tarde'), findsWidgets);
  });
}
