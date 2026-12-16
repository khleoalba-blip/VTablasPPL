import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/ayuda_page.dart';
import 'package:vtablasppl/ui/theme.dart';

class _RepoFalso extends Repositorio {
  List<PrediccionGuardada> guardadas = <PrediccionGuardada>[];

  @override
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async =>
      <Sorteo>[];

  @override
  Future<List<ReglaColor>> cargarReglas() async => <ReglaColor>[];

  @override
  Future<List<PrediccionGuardada>> cargarHistorial() async => guardadas;

  @override
  Future<void> guardarDatos(List<Sorteo> datos) async {}

  @override
  Future<void> guardarReglas(List<ReglaColor> reglas) async {}

  @override
  Future<void> guardarHistorial(List<PrediccionGuardada> historial) async {
    guardadas = historial;
  }

  @override
  Future<PagoBanca?> cargarPago() async => null;
  @override
  Future<void> guardarPago(PagoBanca pago) async {}
}

PrediccionGuardada _prediccion(String fecha, {String? motivo}) =>
    PrediccionGuardada(
      fecha: fecha,
      estado: 'FL',
      turno: 'M',
      ultimaFecha: '11/05/26',
      ordenUltimo: 1,
      top: <int>[12, 34, 56],
      decena: 1,
      terminal: 2,
      total: 30,
      motivo: motivo,
    );

void main() {
  test('la versión de la app coincide con pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final linea = pubspec
        .split('\n')
        .firstWhere((l) => l.trimLeft().startsWith('version:'));
    final version = linea.split(':')[1].trim().split('+').first;

    expect(kVersionApp, version);
  });

  test('el desarrollador está acreditado', () {
    expect(kDesarrollador, 'Ing.YaeCk');
  });

  test('las predicciones se borran de una en una', () async {
    final repo = _RepoFalso();
    final estado = AppState(repo);
    await estado.init();

    await estado.registrarPrediccion(_prediccion('2026-05-11T10:00:00'));
    await estado.registrarPrediccion(
      _prediccion('2026-05-12T10:00:00', motivo: 'Serie sugerida 10-19'),
    );

    expect(estado.historial.length, 2);
    expect(estado.alertas.length, 1);

    await estado.eliminarPrediccion('2026-05-11T10:00:00');

    expect(estado.historial.length, 1);
    expect(estado.historial.first.fecha, '2026-05-12T10:00:00');
    expect(estado.alertas.length, 1);
    expect(repo.guardadas.length, 1);
  });

  test('la campana deja de marcar cuando se leen las alertas', () async {
    final repo = _RepoFalso();
    final estado = AppState(repo);
    await estado.init();

    await estado.registrarPrediccion(_prediccion('2026-05-11T10:00:00'));
    await estado.registrarPrediccion(
      _prediccion('2026-05-12T10:00:00', motivo: 'Serie sugerida 10-19'),
    );

    expect(estado.alertas.length, 1);
    expect(estado.alertasNoLeidas, 1);

    await estado.marcarAlertasLeidas();
    expect(estado.alertasNoLeidas, 0);

    // Limpiar el panel solo vacía la campana: las dos predicciones siguen en
    // Prdcn, que es el registro de lo que se jugó.
    await estado.limpiarPanelAlertas();
    expect(estado.alertas, isEmpty);
    expect(estado.historial.length, 2);
    expect(estado.historial.any((p) => p.motivo != null), isTrue);
  });

  testWidgets('la ayuda muestra versión, autor y glosario', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: construirTema(), home: const AyudaPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cómo funciona la app'), findsOneWidget);

    // La tarjeta "Acerca de" está al final: hay que bajar hasta ella.
    for (var paso = 0; paso < 20; paso++) {
      await tester.drag(find.byType(ListView), const Offset(0, -700));
      await tester.pumpAndSettle();
    }

    expect(find.textContaining(kDesarrollador), findsWidgets);
    expect(find.textContaining('Versión $kVersionApp'), findsWidgets);
  });
}
