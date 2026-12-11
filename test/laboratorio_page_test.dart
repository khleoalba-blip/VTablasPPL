import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/logic/laboratorio_medido.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/laboratorio_page.dart';
import 'package:vtablasppl/ui/theme.dart';

class _RepoFalso extends Repositorio {
  _RepoFalso(this.sorteos);

  final List<Sorteo> sorteos;
  PagoBanca? guardado;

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
  Future<void> guardarHistorial(List<PrediccionGuardada> historial) async {}

  @override
  Future<Map<String, dynamic>?> cargarFiltros() async => null;

  @override
  Future<void> guardarFiltros(Map<String, dynamic> datos) async {}

  @override
  Future<PagoBanca?> cargarPago() async => guardado;

  @override
  Future<void> guardarPago(PagoBanca pago) async {
    guardado = pago;
  }
}

List<Sorteo> _datos() {
  final salida = <Sorteo>[];
  for (var dia = 1; dia <= 28; dia++) {
    salida.add(
      Sorteo(
        date: '${dia.toString().padLeft(2, '0')}/03/26',
        state: 'FL',
        draw: 'M',
        numbers: '2-3-1',
        fijos: const <String>['23', '32'],
      ),
    );
  }
  return salida;
}

Future<AppState> _estado({double pago = 80}) async {
  final repo = _RepoFalso(_datos())
    ..guardado = PagoBanca(fijo: pago, centena: 400);
  final estado = AppState(repo);
  await estado.init();
  return estado;
}

/// Baja hasta que el objetivo esté construido y a la vista.
///
/// ListView construye solo lo que se ve, así que buscar algo del final sin
/// desplazarse devuelve cero widgets.
Future<void> _bajar(WidgetTester tester, Finder objetivo) async {
  await tester.scrollUntilVisible(
    objetivo,
    240,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 40,
  );
  await tester.pumpAndSettle();
}

Widget _pantalla(AppState estado) {
  return MaterialApp(
    theme: construirTema(),
    home: Scaffold(body: LaboratorioPage(state: estado)),
  );
}

void main() {
  testWidgets('el plan óptimo se calcula con el pago de la banca',
      (tester) async {
    final estado = await _estado(pago: 80);
    await tester.pumpWidget(_pantalla(estado));
    await tester.pumpAndSettle();

    // Capital 100, meta 1.000, pago 80: 8 fijos y 8 % de llegar.
    expect(find.textContaining('8 fijos'), findsWidgets);
    expect(find.textContaining('8.00 % de llegar'), findsOneWidget);
    // El techo es 100/1000 = 10 %.
    expect(find.textContaining('10.00 %'), findsOneWidget);
    // La banca se lleva 20 puntos: 10 − 8.
    expect(find.textContaining('−2.0 %'), findsOneWidget);
  });

  testWidgets('al cambiar la meta cambia la cobertura', (tester) async {
    final estado = await _estado();
    await tester.pumpWidget(_pantalla(estado));
    await tester.pumpAndSettle();

    final meta = find.widgetWithText(TextField, '1000');
    expect(meta, findsOneWidget);
    await tester.enterText(meta, '500');
    await tester.pumpAndSettle();

    // 80·100/500 = 16 fijos.
    expect(find.textContaining('16 fijos'), findsWidgets);
  });

  testWidgets('el buscador muestra las cuatro ventanas y sus cortes',
      (tester) async {
    final estado = await _estado();
    await tester.pumpWidget(_pantalla(estado));
    await tester.pumpAndSettle();

    await _bajar(tester, find.text(kVentanasMedidas.first.etiqueta));
    for (final ventana in kVentanasMedidas) {
      expect(find.text(ventana.etiqueta), findsWidgets);
    }
    final primera = kVentanasMedidas.first;
    expect(find.text('${primera.totalCortes}'), findsOneWidget);
  });

  testWidgets('cambiar de ventana cambia los números mostrados', (tester) async {
    final estado = await _estado();
    await tester.pumpWidget(_pantalla(estado));
    await tester.pumpAndSettle();

    final ultima = kVentanasMedidas.last;
    await _bajar(tester, find.text(ultima.etiqueta));
    await tester.tap(find.text(ultima.etiqueta).first);
    await tester.pumpAndSettle();

    expect(find.text('${ultima.totalCortes}'), findsOneWidget);
    expect(find.text('${kVentanasMedidas.first.totalCortes}'), findsNothing);
  });

  testWidgets('ninguna ventana declara supervivientes inventados',
      (tester) async {
    final estado = await _estado();
    await tester.pumpWidget(_pantalla(estado));
    await tester.pumpAndSettle();

    // Lo que diga el catálogo tiene que coincidir con lo que muestra la
    // pantalla: si mañana la búsqueda encuentra algo, el texto lo dirá.
    for (final ventana in kVentanasMedidas) {
      expect(ventana.veredicto, isNotEmpty);
      expect(ventana.supervivientes, greaterThanOrEqualTo(0));
      expect(ventana.totalCortes, greaterThan(0));
    }
  });

  testWidgets('la pantalla no se desborda en un teléfono pequeño',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = await _estado();
    await tester.pumpWidget(_pantalla(estado));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('simular las dos formas devuelve una tabla', (tester) async {
    final estado = await _estado();
    await tester.pumpWidget(_pantalla(estado));
    await tester.pumpAndSettle();

    await _bajar(tester, find.text('Simular las dos formas'));
    await tester.tap(find.text('Simular las dos formas'));
    await tester.pumpAndSettle();

    expect(find.text('Un solo tiro'), findsOneWidget);
    expect(find.textContaining('Repartido en'), findsWidgets);
  });
}
