// Dos cosas de la pestaña Predicción:
// 1. mover el interruptor de secuencia 1 actualiza la tarjeta del historial del
//    mismo sorteo, sin duplicarla;
// 2. los casos del detalle por método se pliegan y se despliegan.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/logic/prediccion.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/home_shell.dart';
import 'package:vtablasppl/ui/theme.dart';

class _RepoFalso extends Repositorio {
  _RepoFalso(this.sorteos);

  final List<Sorteo> sorteos;
  List<PrediccionGuardada> guardadas = <PrediccionGuardada>[];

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
  Future<List<PrediccionGuardada>> cargarHistorial() async => guardadas;
  @override
  Future<void> guardarHistorial(List<PrediccionGuardada> historial) async {
    guardadas = historial;
  }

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
  for (var dia = 1; dia <= 120; dia++) {
    final a = (dia * 3) % 10;
    final b = (dia * 7) % 10;
    salida.add(
      Sorteo(
        date: '${(dia % 28 + 1).toString().padLeft(2, '0')}/05/26',
        state: 'FL',
        draw: 'M',
        numbers: '$a-$a-$b',
        fijos: <String>['$a$b', '$b$a'],
      ),
    );
  }
  return salida;
}

Future<AppState> _montar(
  WidgetTester tester, {
  Future<void> Function(AppState)? antesDeAbrir,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final estado = AppState(_RepoFalso(_datos()));
  await estado.init();
  if (antesDeAbrir != null) await antesDeAbrir(estado);

  await tester.pumpWidget(
    MaterialApp(theme: construirTema(), home: HomeShell(state: estado)),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Predicción'));
  await tester.pumpAndSettle();
  return estado;
}

void main() {
  testWidgets('encender secuencia 1 actualiza la predicción guardada',
      (tester) async {
    // La predicción vieja se siembra antes de abrir la pestaña: si se siembra
    // después, la app ya guardó la suya y hay dos tarjetas.
    final estado = await _montar(
      tester,
      antesDeAbrir: (estado) async {
        final c = MotorPrediccion(datos: estado.datos)
            .calcular(estado: 'FL', turno: 'M');
        await estado.registrarPrediccion(
          PrediccionGuardada(
            fecha: DateTime.now().toIso8601String(),
            estado: 'FL',
            turno: 'M',
            ultimaFecha: c.ultimaFecha ?? '—',
            ordenUltimo: c.ordenUltimo,
            top: const <int>[1, 2, 3],
            decena: null,
            terminal: null,
            total: 5,
            secuencia1: false,
          ),
        );
      },
    );
    expect(estado.historial.length, 1);

    // Se enciende el interruptor.
    await tester.tap(find.text('Incluir secuencia 1'));
    await tester.pumpAndSettle();

    expect(estado.secuencia1, isTrue);
    expect(estado.historial.length, 1, reason: 'no debe duplicar la tarjeta');
    expect(estado.historial.first.secuencia1, isTrue);
    expect(
      estado.historial.first.top,
      isNot(const <int>[1, 2, 3]),
      reason: 'la tarjeta debe traer la predicción nueva',
    );
  });

  testWidgets('los casos del detalle se pliegan y se despliegan',
      (tester) async {
    await _montar(tester);

    // Se baja hasta el detalle por método.
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -420));
      await tester.pumpAndSettle();
    }

    final ver = find.textContaining('Ver los');
    expect(ver, findsWidgets, reason: 'los casos empiezan plegados');

    await tester.ensureVisible(ver.first);
    await tester.pumpAndSettle();
    await tester.tap(ver.first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Ocultar los'), findsWidgets);

    await tester.tap(find.textContaining('Ocultar los').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ocultar los'), findsNothing);
  });
}
