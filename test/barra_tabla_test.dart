// La barra de la tabla, el icono de actualizar y el menú: tres cosas que se
// rompen fácil al tocar la cabecera.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/economia.dart';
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
  Future<PagoBanca?> cargarPago() async => null;
  @override
  Future<void> guardarPago(PagoBanca pago) async {}
}

List<Sorteo> _datos() {
  final salida = <Sorteo>[];
  for (var dia = 1; dia <= 20; dia++) {
    for (final turno in <String>['M', 'E']) {
      salida.add(
        Sorteo(
          date: '${dia.toString().padLeft(2, '0')}/03/26',
          state: 'FL',
          draw: turno,
          numbers: '3-4-1',
          fijos: const <String>['34', '43'],
        ),
      );
    }
  }
  return salida;
}

Future<AppState> _estado() async {
  final estado = AppState(_RepoFalso(_datos()));
  await estado.init();
  return estado;
}

Future<void> _abrir(WidgetTester tester) async {
  final estado = await _estado();
  await tester.pumpWidget(
    MaterialApp(theme: construirTema(), home: HomeShell(state: estado)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('la línea «Todos los meses · Turnos» no se corta a 360 px',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _abrir(tester);

    final texto = find.text('Todos los meses · Turnos');
    expect(texto, findsOneWidget);

    final parrafo = tester.renderObject<RenderParagraph>(texto);
    expect(
      parrafo.didExceedMaxLines,
      isFalse,
      reason: 'el resumen se está cortando: ${parrafo.text.toPlainText()}',
    );

    // Los cuatro botones de la barra siguen enteros y en su lugar.
    for (final tip in <String>[
      'Reglas de color',
      'Buscar patrón',
      'Filtros',
      'Exportar',
    ]) {
      expect(find.byTooltip(tip), findsOneWidget, reason: 'falta $tip');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('el icono de actualizar es la nube con la flecha', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _abrir(tester);

    final barra = find.byType(AppBar);
    expect(
      find.descendant(
        of: barra,
        matching: find.byIcon(Icons.cloud_download_outlined),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Actualizar base'), findsOneWidget);
  });

  testWidgets('los iconos del menú de tres puntos son negros', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _abrir(tester);

    await tester.tap(find.byTooltip('Herramientas'));
    await tester.pumpAndSettle();

    final items = find.byWidgetPredicate((w) => w is PopupMenuItem<dynamic>);
    expect(items, findsNWidgets(5));
    expect(find.text('Laboratorio de fórmulas'), findsOneWidget);

    for (final icono in tester.widgetList<Icon>(
      find.descendant(of: items, matching: find.byType(Icon)),
    )) {
      expect(icono.color, Colors.black, reason: 'el icono ${icono.icon} no es negro');
    }
  });
}
