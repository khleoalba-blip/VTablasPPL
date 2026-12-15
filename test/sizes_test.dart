import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/home_shell.dart';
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
  for (var mes = 1; mes <= 6; mes++) {
    for (var dia = 1; dia <= 28; dia++) {
      for (final turno in kTurnosPorState['GA']!) {
        salida.add(
          Sorteo(
            date: '${dia.toString().padLeft(2, '0')}/'
                '${mes.toString().padLeft(2, '0')}/26',
            state: 'GA',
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

Future<void> _probar(
  WidgetTester tester,
  Size tamano, {
  double texto = 1,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final estado = AppState(_RepoFalso(_datos()));
  await estado.init();
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: tamano, textScaler: TextScaler.linear(texto)),
      child: MaterialApp(
        theme: construirTema(),
        home: HomeShell(state: estado),
      ),
    ),
  );
  await tester.pumpAndSettle();

  final cajas = find.byType(TablaGrid).evaluate();
  Size? tamanoTabla;
  if (cajas.isNotEmpty) {
    final caja = cajas.first.renderObject as RenderBox?;
    tamanoTabla = caja?.size;
  }

  final vertical = find
      .byType(Scrollable)
      .evaluate()
      .map((e) => (e as StatefulElement).state as ScrollableState)
      .firstWhere((s) => s.widget.axisDirection == AxisDirection.down);

  debugPrint(
    'viewport $tamano texto x$texto -> tabla=$tamanoTabla '
    'vp=${vertical.position.viewportDimension.toStringAsFixed(1)} '
    'max=${vertical.position.maxScrollExtent.toStringAsFixed(1)}',
  );
}

void main() {
  testWidgets('tamanos de pantalla', (tester) async {
    await _probar(tester, const Size(412, 915));
    await _probar(tester, const Size(360, 640));
    await _probar(tester, const Size(360, 640), texto: 1.3);
    await _probar(tester, const Size(320, 568));
    await _probar(tester, const Size(640, 360));
  });
}
