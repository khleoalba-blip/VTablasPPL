import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/data/charadas.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/home_shell.dart';
import 'package:vtablasppl/ui/theme.dart';

class _RepoFalso extends Repositorio {
  _RepoFalso(this.sorteos, {this.historial = const <PrediccionGuardada>[]});

  final List<Sorteo> sorteos;
  final List<PrediccionGuardada> historial;

  @override
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async =>
      sorteos;

  @override
  Future<List<ReglaColor>> cargarReglas() async => <ReglaColor>[];

  @override
  Future<List<PrediccionGuardada>> cargarHistorial() async => historial;

  @override
  Future<void> guardarDatos(List<Sorteo> datos) async {}

  @override
  Future<void> guardarReglas(List<ReglaColor> reglas) async {}

  @override
  Future<void> guardarHistorial(List<PrediccionGuardada> historial) async {}
  @override
  Future<Map<String, dynamic>?> cargarFiltros() async => null;

  @override
  Future<void> guardarFiltros(Map<String, dynamic> datos) async {}

  @override
  Future<PagoBanca?> cargarPago() async => null;
  @override
  Future<void> guardarPago(PagoBanca pago) async {}
}

List<Sorteo> _datos() {
  final salida = <Sorteo>[];
  for (var dia = 1; dia <= 3; dia++) {
    for (final estado in <String>['FL', 'GA']) {
      for (final turno in <String>['M', 'E']) {
        salida.add(
          Sorteo(
            date: '${dia.toString().padLeft(2, '0')}/05/26',
            state: estado,
            draw: turno,
            numbers: '1-2-3',
            fijos: const <String>['23', '32'],
          ),
        );
      }
    }
  }
  return salida;
}

/// Una predicción guardada con su jugada principal, como la deja el asesor.
PrediccionGuardada _conJugada() => PrediccionGuardada(
      fecha: '2026-05-03T10:00:00.000',
      estado: 'FL',
      turno: 'M',
      ultimaFecha: '03/05/26',
      ordenUltimo: 3,
      top: const <int>[23, 32, 7, 45, 12],
      decena: 2,
      terminal: 3,
      total: 12,
      juego: const <int>[23, 32, 7],
      juegoPorFijo: 33.33,
      juegoPremio: 2666.4,
      juegoProbabilidad: 3,
    );

Future<void> _abrirPrdcn(WidgetTester tester, AppState estado) async {
  // Precarga los assets fuera del reloj falso del test.
  await tester.runAsync(() async {
    await Charadas.numeros();
    await Charadas.cadena();
    await Charadas.palabras();
    await Charadas.extras();
  });

  await tester.pumpWidget(
    MaterialApp(theme: construirTema(), home: HomeShell(state: estado)),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text('Historial'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Prdcn'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Historial muestra hoy, mes y extras', (tester) async {
    tester.view.physicalSize = const Size(380, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = AppState(_RepoFalso(_datos()));
    await estado.init();

    await _abrirPrdcn(tester, estado);
    expect(find.textContaining('Todavía no has guardado'), findsOneWidget);

    // Hoy
    await tester.tap(find.text('Hoy'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Historial del día'), findsOneWidget);

    // Mes
    await tester.tap(find.text('Mes'));
    await tester.pumpAndSettle();
    expect(find.text('Historial por mes'), findsOneWidget);
    expect(find.text('12 sorteos'), findsOneWidget);

    // Prdcn (vacío)
    await tester.tap(find.text('Prdcn'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Todavía no has guardado'), findsOneWidget);

    // Extras
    await tester.tap(find.text('Extras'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Charada'), findsOneWidget);
    expect(find.text('Cadena de charada'), findsOneWidget);
    expect(find.text('Adivinanza lúdica'), findsOneWidget);

    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Adivinanzas y especiales'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la tarjeta de Prdcn trae la jugada principal', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = AppState(_RepoFalso(_datos(), historial: <PrediccionGuardada>[
      _conJugada(),
    ]));
    await estado.init();

    await _abrirPrdcn(tester, estado);

    expect(find.text('Prdcn (1)'), findsOneWidget);
    expect(find.text('Jugada principal'), findsOneWidget);
    expect(find.text('3 fijos'), findsOneWidget);
    expect(find.textContaining('33.33'), findsWidgets);
    expect(find.textContaining('2,666.40'), findsWidgets);
    expect(find.textContaining('% de llegar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin jugada guardada la tarjeta no inventa el bloque',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final vieja = PrediccionGuardada(
      fecha: '2026-05-01T10:00:00.000',
      estado: 'FL',
      turno: 'M',
      ultimaFecha: '01/05/26',
      ordenUltimo: 1,
      top: const <int>[23, 32],
      decena: 2,
      terminal: 3,
      total: 12,
    );

    final estado = AppState(
      _RepoFalso(_datos(), historial: <PrediccionGuardada>[vieja]),
    );
    await estado.init();

    await _abrirPrdcn(tester, estado);

    expect(find.text('Prdcn (1)'), findsOneWidget);
    expect(find.text('Jugada principal'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
