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

/// Dos loterías en el mismo año, con un fijo repetido (`23`) para poder
/// comprobar el efecto de una regla.
List<Sorteo> _datos() {
  final salida = <Sorteo>[];
  for (var dia = 1; dia <= 28; dia++) {
    for (final estado in <String>['FL', 'GA']) {
      for (final turno in kTurnosPorState[estado]!) {
        salida.add(
          Sorteo(
            date: '${dia.toString().padLeft(2, '0')}/03/26',
            state: estado,
            draw: turno,
            numbers: '2-3-1',
            fijos: const <String>['23', '32'],
          ),
        );
      }
    }
  }
  return salida;
}

void main() {
  testWidgets('los filtros y las reglas se aplican en caliente',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = AppState(_RepoFalso(_datos()));
    await estado.init();
    await tester.pumpWidget(
      MaterialApp(theme: construirTema(), home: HomeShell(state: estado)),
    );
    await tester.pumpAndSettle();

    expect(estado.estado, 'FL');
    var tabla = tester.widget<TablaGrid>(find.byType(TablaGrid)).tabla;
    expect(tabla.titulo, contains('FL'));

    // 1) cambiar la lotería debe repintar la tabla sin reiniciar la app
    estado.setEstado('GA');
    await tester.pumpAndSettle();
    tabla = tester.widget<TablaGrid>(find.byType(TablaGrid)).tabla;
    expect(tabla.titulo, contains('GA'),
        reason: 'la tabla no se actualizó al cambiar de lotería');

    // 2) agregar una regla de color debe verse de inmediato
    final antes = tabla.filas
        .expand((fila) => fila)
        .where((celda) => celda.fondo == const Color(0xFFFF0000))
        .length;
    expect(antes, 0);

    await estado.agregarRegla(
      const ReglaColor(tipo: 'completo', digito: '23', color: '#FF0000'),
    );
    await tester.pumpAndSettle();

    tabla = tester.widget<TablaGrid>(find.byType(TablaGrid)).tabla;
    final despues = tabla.filas
        .expand((fila) => fila)
        .where((celda) => celda.fondo == const Color(0xFFFF0000))
        .length;
    expect(despues, greaterThan(0),
        reason: 'la regla de color no se aplicó en caliente');

    // 3) y al quitarla, la tabla vuelve a quedar sin ese color
    await estado.eliminarRegla(0);
    await tester.pumpAndSettle();
    tabla = tester.widget<TablaGrid>(find.byType(TablaGrid)).tabla;
    final trasEliminar = tabla.filas
        .expand((fila) => fila)
        .where((celda) => celda.fondo == const Color(0xFFFF0000))
        .length;
    expect(trasEliminar, 0);
  });
}
