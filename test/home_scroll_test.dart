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
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async {
    return sorteos;
  }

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

void main() {
  testWidgets('scroll vertical dentro de la pantalla real', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = AppState(_RepoFalso(_datos()));
    await estado.init();
    await tester.pumpWidget(
      MaterialApp(theme: construirTema(), home: HomeShell(state: estado)),
    );
    await tester.pumpAndSettle();

    debugPrint('anios=${estado.anios} anio=${estado.anio} estado=${estado.estado}');
    final tabla = estado.construirTabla();
    debugPrint(
      'tabla filas=${tabla?.filas.length} anchoTotal=${tabla?.anchoTotal} '
      'altoFila=${tabla?.altoFila}',
    );

    final scrollables = find.byType(Scrollable);
    debugPrint('scrollables: ${scrollables.evaluate().length}');
    for (final elemento in scrollables.evaluate()) {
      final s = (elemento as StatefulElement).state as ScrollableState;
      debugPrint(
        '  eje=${s.widget.axisDirection} '
        'max=${s.position.maxScrollExtent.toStringAsFixed(1)} '
        'viewport=${s.position.viewportDimension.toStringAsFixed(1)}',
      );
    }

    final verticales = scrollables.evaluate().map((e) {
      return (e as StatefulElement).state as ScrollableState;
    }).where((s) => s.widget.axisDirection == AxisDirection.down).toList();

    debugPrint('verticales: ${verticales.length}');
    for (final v in verticales) {
      debugPrint('  max=${v.position.maxScrollExtent} vp=${v.position.viewportDimension}');
    }

    final horizontal = scrollables.evaluate().map((e) {
      return (e as StatefulElement).state as ScrollableState;
    }).firstWhere((s) => s.widget.axisDirection == AxisDirection.right);
    final vertical = verticales.first;

    // 1) arrastre vertical puro
    await tester.drag(find.byType(TablaGrid), const Offset(0, -150));
    await tester.pumpAndSettle();
    debugPrint(
      'tras arrastre vertical puro -> v=${vertical.position.pixels.toStringAsFixed(1)} '
      'h=${horizontal.position.pixels.toStringAsFixed(1)}',
    );

    // 2) volver arriba y probar un arrastre diagonal (como un dedo real)
    vertical.position.jumpTo(0);
    horizontal.position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(TablaGrid), const Offset(-80, -220));
    await tester.pumpAndSettle();
    debugPrint(
      'tras arrastre diagonal -> v=${vertical.position.pixels.toStringAsFixed(1)} '
      'h=${horizontal.position.pixels.toStringAsFixed(1)}',
    );
  });
}
