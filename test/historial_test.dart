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
  _RepoFalso(this.sorteos);
  final List<Sorteo> sorteos;

  @override
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async =>
      sorteos;

  @override
  Future<List<ReglaColor>> cargarReglas() async => <ReglaColor>[];

  @override
  Future<List<PrediccionGuardada>> cargarHistorial() async =>
      <PrediccionGuardada>[];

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

void main() {
  testWidgets('Historial muestra hoy, mes y extras', (tester) async {
    tester.view.physicalSize = const Size(380, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = AppState(_RepoFalso(_datos()));
    await estado.init();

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

    // Hoy
    expect(find.textContaining('Historial del día'), findsOneWidget);

    // Mes
    await tester.tap(find.text('Mes'));
    await tester.pumpAndSettle();
    expect(find.text('Historial por mes'), findsOneWidget);
    expect(find.text('12 sorteos'), findsOneWidget);

    // Predicciones (vacío)
    await tester.tap(find.text('Predicciones'));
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
}
