// Backtest histórico del asesor completo. Se ejecuta con: flutter test test/backtest_asesor_test.dart
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/logic/backtest_asesor.dart';

Map<String, List<String>> _cargarCharada() {
  final raw = jsonDecode(
    File('assets/data/charada.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return <String, List<String>>{
    for (final entry in raw.entries)
      if (entry.value is List)
        entry.key: (entry.value as List).whereType<String>().toList(),
  };
}

void main() {
  test('asesor completo: walk-forward contra baseline aleatorio', () {
    final todos = parsearSorteos(
      File('assets/data/sorteos_seed.json').readAsStringSync(),
    );
    final charada = _cargarCharada();

    final resultado = medirAsesorWalkForward(
      datos: todos,
      charada: charada,
      // Muestra inicial equilibrada con el backtest de los cinco métodos.
      series: const <SerieAsesorBacktest>[
        SerieAsesorBacktest(estado: 'FL', turno: 'M', cortes: 40),
        SerieAsesorBacktest(estado: 'FL', turno: 'E', cortes: 40),
        SerieAsesorBacktest(estado: 'GA', turno: 'M', cortes: 40),
        SerieAsesorBacktest(estado: 'NY', turno: 'E', cortes: 40),
      ],
    );

    expect(resultado.series, isNotEmpty);
    expect(resultado.cortes, greaterThan(0));
    expect(resultado.omitidos, greaterThanOrEqualTo(0));
    expect(resultado.series.every((s) => s.cortes + s.omitidos == s.solicitados), isTrue);
    expect(resultado.metricas.map((m) => m.k), <int>[1, 3, 5, 10]);
    expect(
      resultado.series.map((s) => '${s.estado}_${s.turno}').toSet(),
      containsAll(<String>['FL_M', 'FL_E', 'GA_M', 'NY_E']),
    );
    expect(
      resultado.cortes,
      resultado.series.fold<int>(0, (total, serie) => total + serie.cortes),
    );
    expect(
      resultado.metricas.every((m) => m.cortes == resultado.cortes),
      isTrue,
    );

    // ignore: avoid_print
    print('\n===== ASESOR WALK-FORWARD (${resultado.cortes} cortes) =====');
    for (final serie in resultado.series) {
      // ignore: avoid_print
      print('\n${serie.estado} ${serie.turno}: ${serie.desde} a ${serie.hasta}'
          ' (${serie.cortes} cortes, ${serie.omitidos} omitidos)');
      for (final m in serie.metricas) {
        // ignore: avoid_print
        print('Top ${m.k}: ${m.tasa.toStringAsFixed(2)} %'
            ' | azar ${m.azar.toStringAsFixed(2)} %'
            ' | z ${m.zVsAzar.toStringAsFixed(2)}');
      }
    }

    // ignore: avoid_print
    print('\n-- Agregado --');
    for (final m in resultado.metricas) {
      // ignore: avoid_print
      print('Top ${m.k}: ${m.aciertos}/${m.cortes}'
          ' = ${m.tasa.toStringAsFixed(2)} %'
          ' | azar ${m.azar.toStringAsFixed(2)} %'
          ' | exceso ${m.excesoSobreAzar.toStringAsFixed(2)} pp'
          ' | IC95 % ${m.limiteInferior95.toStringAsFixed(2)}–'
          '${m.limiteSuperior95.toStringAsFixed(2)}'
          ' | z ${m.zVsAzar.toStringAsFixed(2)}');
    }

    // Esta prueba mide y reporta; no exige superar el azar.
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('baseline y métricas no dependen del tamaño del ranking observado', () {
    const top10 = MedidaTopAsesor(k: 10, aciertos: 12, cortes: 100);
    expect(top10.tasa, 12);
    expect(top10.azar, 10);
    expect(top10.excesoSobreAzar, 2);
    expect(top10.limiteInferior95, lessThan(top10.tasa));
    expect(top10.limiteSuperior95, greaterThan(top10.tasa));
  });
}
