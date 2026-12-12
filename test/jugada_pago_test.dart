// Los campos de pago se pueden escribir: el bug era que cada tecla recortaba
// el valor y reescribía el campo, así que escribir "85" terminaba en "10".
import 'package:flutter/material.dart';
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
  Future<void> guardarHistorial(List<PrediccionGuardada> h) async {}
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
  for (var dia = 1; dia <= 40; dia++) {
    final a = (dia * 3) % 10;
    final b = (dia * 7) % 10;
    salida.add(
      Sorteo(
        date: '${dia.toString().padLeft(2, '0')}/05/26',
        state: 'FL',
        draw: 'M',
        numbers: '$a-$a-$b',
        fijos: <String>['$a$b', '$b$a'],
      ),
    );
  }
  return salida;
}

Future<AppState> _pantalla(WidgetTester tester) async {
  final estado = AppState(_RepoFalso(_datos()));
  await estado.init();
  await tester.pumpWidget(
    MaterialApp(theme: construirTema(), home: HomeShell(state: estado)),
  );
  await tester.pumpAndSettle();
  // Jugada vive en el menú de herramientas, no en la barra de abajo.
  await tester.tap(find.byTooltip('Herramientas'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Jugada').last);
  await tester.pumpAndSettle();
  return estado;
}

void main() {
  testWidgets('se puede escribir el pago del fijo sin que lo recorte',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = await _pantalla(tester);
    final campo = find.byKey(const Key('pagoFijo'));

    // Se escribe dígito a dígito, como una persona.
    await tester.enterText(campo, '8');
    await tester.pump();
    expect(
      tester.widget<TextField>(campo).controller!.text,
      '8',
      reason: 'el 8 no debe convertirse en 10 mientras se escribe',
    );

    await tester.enterText(campo, '85');
    await tester.pump();
    expect(tester.widget<TextField>(campo).controller!.text, '85');

    // Al confirmar se guarda.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(estado.pago.fijo, 85);
  });

  testWidgets('la centena también se puede editar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = await _pantalla(tester);
    final campo = find.byKey(const Key('pagoCentena'));

    await tester.enterText(campo, '450');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(estado.pago.centena, 450);
  });

  testWidgets('un valor fuera de rango no se guarda', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = await _pantalla(tester);
    final antes = estado.pago.fijo;
    final campo = find.byKey(const Key('pagoFijo'));

    await tester.enterText(campo, '5');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(estado.pago.fijo, antes);
    expect(tester.takeException(), isNull);
  });
}
