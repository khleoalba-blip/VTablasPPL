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

List<Sorteo> _serie({int dias = 150}) {
  final salida = <Sorteo>[];
  for (var d = 0; d < dias; d++) {
    final fecha = DateTime(2025, 12, 1 + d);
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
  testWidgets('modo patrón: casillas, objetivo y ventana de búsqueda',
      (tester) async {
    await _montar(tester);

    await tester.tap(find.byTooltip('Buscar patrón'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Patrón · 0 casillas'), findsOneWidget);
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

    // Pulsación larga: marca el objetivo, con fijo o sin él.
    final objetivo = find.byKey(const ValueKey<String>('patron-20260111|E'));
    await tester.ensureVisible(objetivo);
    await tester.pumpAndSettle();
    await tester.longPress(objetivo);
    await tester.pumpAndSettle();
    expect(find.textContaining('Objetivo:'), findsOneWidget);

    // Buscar abre la hoja con los filtros y los dos caminos.
    await tester.tap(find.widgetWithText(FilledButton, 'Buscar'));
    await tester.pumpAndSettle();
    expect(find.text('Buscar el patrón'), findsOneWidget);
    expect(find.text('Rotativo'), findsOneWidget);
    expect(find.text('Búsqueda global'), findsOneWidget);

    final boton = find.widgetWithText(OutlinedButton, 'Buscar');
    await tester.ensureVisible(boton);
    await tester.pumpAndSettle();
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.text('Patrón dibujado'), findsOneWidget);
    expect(find.textContaining('Objetivo:'), findsWidgets);
  });

  testWidgets('la ventana muestra el patrón, los fijos del marco y el objetivo',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final datos = _serie();
    _poner(datos, DateTime(2026, 1, 4), 'M', '88'); // vecino de arriba
    _poner(datos, DateTime(2025, 12, 30), 'M', '96'); // semana de arriba
    _poner(datos, DateTime(2025, 12, 15), 'M', '95'); // fuera de la ventana
    _poner(datos, DateTime(2026, 1, 5), 'M', '91');
    _poner(datos, DateTime(2026, 1, 7), 'E', '92');
    _poner(datos, DateTime(2026, 1, 9), 'E', '77'); // objetivo
    _poner(datos, DateTime(2026, 1, 16), 'E', '97'); // semana de abajo
    _poner(datos, DateTime(2026, 2, 10), 'M', '91');
    _poner(datos, DateTime(2026, 2, 12), 'E', '92');
    _poner(datos, DateTime(2026, 2, 14), 'E', '33');

    final estado = AppState(_RepoFalso(datos));
    await estado.init();

    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: <CeldaOrigen>[
        const CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        const CeldaOrigen(orden: 20260107, turno: 'E', fijo: '92'),
      ],
      objetivo: const CeldaOrigen(orden: 20260109, turno: 'E', fijo: '77'),
    )!;

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        home: PatronResultadosPage(
          state: estado,
          patron: patron,
          indices: indicesDe(datos),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Patrón dibujado'), findsOneWidget);
    expect(find.text('2 casillas'), findsOneWidget);

    // Arriba van las dos tarjetas nuevas: objetivos y entorno del dibujo.
    expect(find.text('Objetivos'), findsOneWidget);
    expect(find.text('Entorno del dibujo'), findsOneWidget);
    expect(find.textContaining('2 apariciones'), findsWidgets);

    // La lista de apariciones queda debajo: se baja hasta ella.
    await tester.dragUntilVisible(
      find.text('De la más nueva a la más vieja'),
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('apariciones'), findsWidgets);

    await tester.dragUntilVisible(
      find.textContaining('10/02/26'),
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('10/02/26'), findsWidgets);

    // El objetivo se lee en cada aparición, y cambia.
    await tester.dragUntilVisible(
      find.textContaining('Objetivo: 33'),
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Objetivo: 33'), findsWidgets);
    expect(tester.takeException(), isNull);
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
        home: PatronResultadosPage(
          state: estado,
          patron: patron,
          indices: indicesDe(datos),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('no se repite en el historial'),
      findsOneWidget,
    );
  });
}
