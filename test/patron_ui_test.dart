// El modo patrón en la tabla y la ventana de resultados.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/home_shell.dart';
import 'package:vtablasppl/ui/patron_resultados_page.dart';
import 'package:vtablasppl/ui/theme.dart';
import 'package:vtablasppl/ui/widgets/tabla_grid.dart';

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

String _f(DateTime fecha) =>
    '${fecha.day.toString().padLeft(2, '0')}/'
    '${fecha.month.toString().padLeft(2, '0')}/'
    '${(fecha.year % 100).toString().padLeft(2, '0')}';

List<Sorteo> _serie({int dias = 120}) {
  final salida = <Sorteo>[];
  for (var d = 0; d < dias; d++) {
    final fecha = DateTime(2026, 1, 1 + d);
    for (final turno in kTurnosPorState['FL']!) {
      final valor = (d * 5 + turno.codeUnitAt(0)) % 80;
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

void _poner(List<Sorteo> datos, DateTime fecha, String turno, String fijo) {
  final orden = fecha.year * 10000 + fecha.month * 100 + fecha.day;
  for (var i = 0; i < datos.length; i++) {
    if (datos[i].orden == orden && datos[i].draw == turno) {
      datos[i] = Sorteo(
        date: datos[i].date,
        state: datos[i].state,
        draw: datos[i].draw,
        numbers: datos[i].numbers,
        fijos: <String>[fijo],
      );
      return;
    }
  }
}

Future<AppState> _montar(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final estado = AppState(_RepoFalso(_serie()));
  await estado.init();
  await tester.pumpWidget(
    MaterialApp(theme: construirTema(), home: HomeShell(state: estado)),
  );
  await tester.pumpAndSettle();
  return estado;
}

void main() {
  testWidgets('se activa el modo patrón y se eligen casillas', (tester) async {
    await _montar(tester);

    expect(find.byTooltip('Buscar patrón'), findsOneWidget);
    await tester.tap(find.byTooltip('Buscar patrón'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Patrón · 0 casillas'), findsOneWidget);
    expect(find.text('Buscar'), findsOneWidget);

    // La tabla no cambió: sigue en su sitio, con las mismas casillas.
    expect(find.byType(TablaGrid), findsOneWidget);

    for (final clave in <String>['20260105|M', '20260107|E']) {
      final celda = find.byKey(ValueKey<String>('patron-$clave'));
      expect(celda, findsOneWidget, reason: 'la casilla $clave debe existir');
      await tester.ensureVisible(celda);
      await tester.pumpAndSettle();
      await tester.tap(celda);
      await tester.pumpAndSettle();
    }

    expect(find.textContaining('Patrón · 2 casillas'), findsOneWidget);

    // Al tocar de nuevo la misma casilla se deselecciona.
    final otraVez = find.byKey(const ValueKey<String>('patron-20260105|M'));
    await tester.ensureVisible(otraVez);
    await tester.pumpAndSettle();
    await tester.tap(otraVez);
    await tester.pumpAndSettle();
    expect(find.textContaining('Patrón · 1 casilla'), findsOneWidget);

    // Salir vuelve a la barra normal.
    await tester.tap(find.byTooltip('Salir del modo patrón'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Buscar patrón'), findsOneWidget);
    expect(find.textContaining('Patrón ·'), findsNothing);
  });

  testWidgets('la ventana de resultados muestra el patrón y sus apariciones',
      (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final datos = _serie();
    _poner(datos, DateTime(2026, 1, 5), 'M', '91');
    _poner(datos, DateTime(2026, 1, 7), 'E', '92');
    _poner(datos, DateTime(2026, 2, 10), 'M', '91');
    _poner(datos, DateTime(2026, 2, 12), 'E', '92');

    final estado = AppState(_RepoFalso(datos));
    await estado.init();

    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: <CeldaOrigen>[
        const CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        const CeldaOrigen(orden: 20260107, turno: 'E', fijo: '92'),
      ],
    )!;

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        home: PatronResultadosPage(state: estado, patron: patron),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Patrón dibujado'), findsOneWidget);
    expect(find.text('2 casillas'), findsOneWidget);
    expect(find.text('De la más nueva a la más vieja'), findsOneWidget);
    expect(find.text('2 apariciones'), findsOneWidget);
    expect(find.textContaining('10/02/26'), findsWidgets);
    expect(find.textContaining('05/01/26'), findsWidgets);
    expect(find.textContaining('Después:'), findsWidgets);
    // Solo las casillas del patrón llevan valor.
    expect(find.text('91'), findsWidgets);
    expect(find.text('92'), findsWidgets);
  });

  testWidgets('sin apariciones avisa con claridad', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final datos = _serie();
    _poner(datos, DateTime(2026, 1, 5), 'M', '97');
    _poner(datos, DateTime(2026, 1, 7), 'E', '98');

    final estado = AppState(_RepoFalso(datos));
    await estado.init();

    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: <CeldaOrigen>[
        const CeldaOrigen(orden: 20260105, turno: 'M', fijo: '97'),
        const CeldaOrigen(orden: 20260105, turno: 'E', fijo: '98'),
      ],
    )!;

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        home: PatronResultadosPage(state: estado, patron: patron),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('no se repite en el historial'),
      findsOneWidget,
    );
  });
}
