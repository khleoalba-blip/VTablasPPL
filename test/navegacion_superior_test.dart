// Pruebas de la navegación superior: una sola barra y refresco al instante.
//
// Estas cosas se rompieron al mover páginas de la barra inferior al menú de
// arriba (y Reglas a la barra de la tabla), así que quedan cubiertas aquí.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/home_shell.dart';
import 'package:vtablasppl/ui/reglas_page.dart';
import 'package:vtablasppl/ui/theme.dart';

class _RepoFalso extends Repositorio {
  _RepoFalso(this.sorteos);

  final List<Sorteo> sorteos;
  List<ReglaColor> reglas = <ReglaColor>[];

  @override
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async =>
      sorteos;

  @override
  Future<List<ReglaColor>> cargarReglas() async => reglas;

  @override
  Future<void> guardarDatos(List<Sorteo> datos) async {}

  @override
  Future<void> guardarReglas(List<ReglaColor> nuevas) async {
    reglas = nuevas;
  }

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
    salida.add(
      Sorteo(
        date: '${dia.toString().padLeft(2, '0')}/03/26',
        state: 'FL',
        draw: 'M',
        numbers: '3-4-1',
        fijos: const <String>['34', '43'],
      ),
    );
  }
  return salida;
}

Future<AppState> _estado() async {
  final estado = AppState(_RepoFalso(_datos()));
  await estado.init();
  return estado;
}

Widget _app(AppState estado) => MaterialApp(
      theme: construirTema(),
      home: HomeShell(state: estado),
    );

void main() {
  testWidgets('la ayuda abierta muestra una sola barra superior',
      (tester) async {
    final estado = await _estado();
    await tester.pumpWidget(_app(estado));
    await tester.pumpAndSettle();

    await _abrirMenu(tester, 'Ayuda');

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Ayuda'), findsOneWidget);
  });

  testWidgets('las reglas de color se ven al instante mientras la página está abierta',
      (tester) async {
    final estado = await _estado();
    await tester.pumpWidget(_app(estado));
    await tester.pumpAndSettle();

    await _abrirReglas(tester);
    expect(find.byType(ReglasPage), findsOneWidget);
    expect(find.textContaining('Todavía no hay reglas'), findsOneWidget);

    // Se agrega una regla por el estado, como haría el formulario.
    await estado.agregarRegla(
      const ReglaColor(tipo: 'completo', digito: '34', color: '#FF0000'),
    );
    await tester.pumpAndSettle();

    // Sin salir de la página, la lista ya la muestra.
    expect(find.textContaining('Todavía no hay reglas'), findsNothing);
    expect(find.textContaining('34'), findsWidgets);
  });

  testWidgets('borrar una regla también se refleja al instante', (tester) async {
    final estado = await _estado();
    await estado.agregarRegla(
      const ReglaColor(tipo: 'completo', digito: '12', color: '#00FF00'),
    );
    await tester.pumpWidget(_app(estado));
    await tester.pumpAndSettle();

    await _abrirReglas(tester);
    expect(find.textContaining('12'), findsWidgets);

    await estado.eliminarRegla(0);
    await tester.pumpAndSettle();

    expect(find.textContaining('Todavía no hay reglas'), findsOneWidget);
  });
}

/// Las reglas de color se abren desde la barra de la tabla.
Future<void> _abrirReglas(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Reglas de color'));
  await tester.pumpAndSettle();
}

/// Abre el menu de herramientas y entra a la opción pedida.
Future<void> _abrirMenu(WidgetTester tester, String opcion) async {
  await tester.tap(find.byTooltip('Herramientas'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(opcion).last);
  await tester.pumpAndSettle();
}
