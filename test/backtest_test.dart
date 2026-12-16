import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/logic/prediccion.dart';
import 'package:vtablasppl/models/sorteo.dart';

/// Simulación sobre datos reales: se corta el historial en cada sorteo y se
/// mide si la configuración habría acertado. Sirve para elegir con números y
/// no a ojo qué regla de "serie activa" y qué ventana de cuadrantes usar.
void main() {
  final todos = parsearSorteos(
    File('assets/data/sorteos_seed.json').readAsStringSync(),
  );

  List<Sorteo> serie(String estado, String turno) => todos
      .where((s) => s.state == estado && s.draw == turno)
      .toList(growable: false);

  final indiceGlobal = <int, int>{
    for (var i = 0; i < todos.length; i++) todos[i].orden: i,
  };

  int? serieSegun(List<FijoConvergido> top, String regla) {
    if (top.isEmpty) return null;
    final porDecena = <int, List<int>>{};
    for (final f in top) {
      (porDecena[f.fijo ~/ 10] ??= <int>[]).add(f.frecuencia);
    }
    final total = top.fold<int>(0, (a, f) => a + f.frecuencia);

    int peso(List<int> lista) => lista.fold<int>(0, (a, b) => a + b);

    final candidatas = <int, int>{};
    for (final entrada in porDecena.entries) {
      final w = peso(entrada.value);
      final cumple = switch (regla) {
        'v1' => entrada.value.length >= 2 || (total > 0 && w / total >= 0.20),
        'v2' => entrada.value.length >= 3,
        'v3' => true,
        'v4' => entrada.value.length >= 2,
        _ => false,
      };
      if (cumple) candidatas[entrada.key] = w;
    }
    if (candidatas.isEmpty) return null;
    final ordenadas = candidatas.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ordenadas.first.key;
  }

  test('backtest: top, series, cuadrantes y métodos', () {
    final reloj = Stopwatch()..start();

    // Acumuladores por configuración.
    var top1 = 0, top3 = 0, top5 = 0, top10 = 0, casos = 0;
    final seriesAciertos = <String, int>{'v1': 0, 'v2': 0, 'v3': 0, 'v4': 0};
    final seriesCasos = <String, int>{'v1': 0, 'v2': 0, 'v3': 0, 'v4': 0};
    final cuadranteAciertos = <int, int>{20: 0, 30: 0, 50: 0, 100: 0};
    final cuadranteCasos = <int, int>{20: 0, 30: 0, 50: 0, 100: 0};
    final metodo1 = <String, int>{};
    final metodo3 = <String, int>{};
    final metodoCasos = <String, int>{};

    final muestras = <({String estado, String turno, int cortes})>[
      (estado: 'FL', turno: 'M', cortes: 90),
      (estado: 'FL', turno: 'E', cortes: 60),
      (estado: 'GA', turno: 'M', cortes: 50),
      (estado: 'NY', turno: 'E', cortes: 40),
    ];

    for (final muestra in muestras) {
      final lista = serie(muestra.estado, muestra.turno);
      final desde = lista.length - muestra.cortes;
      if (desde < 500) continue;

      for (var i = desde; i < lista.length - 1; i++) {
        final corte = indiceGlobal[lista[i].orden]! + 1;
        final historial = todos.sublist(0, corte);
        final motor = MotorPrediccion(datos: historial);
        final convergencia = motor.calcular(
          estado: muestra.estado,
          turno: muestra.turno,
        );
        if (convergencia.vacio) continue;

        final real = int.parse(lista[i + 1].fijos.first);
        final posiciones = <int>[
          for (var p = 0; p < convergencia.top.length; p++)
            if (convergencia.top[p].fijo == real) p,
        ];
        final posicion = posiciones.isEmpty ? -1 : posiciones.first;

        casos++;
        if (posicion == 0) top1++;
        if (posicion >= 0 && posicion < 3) top3++;
        if (posicion >= 0 && posicion < 5) top5++;
        if (posicion >= 0) top10++;

        for (final regla in seriesAciertos.keys) {
          final decena = serieSegun(convergencia.top, regla);
          if (decena == null) continue;
          seriesCasos[regla] = (seriesCasos[regla] ?? 0) + 1;
          if (decena == real ~/ 10) {
            seriesAciertos[regla] = (seriesAciertos[regla] ?? 0) + 1;
          }
        }

        // Cuadrante dominante con distintas ventanas.
        for (final ventana in cuadranteCasos.keys) {
          final desdeQ = i + 1 - ventana;
          if (desdeQ < 0) continue;
          final conteo = <int, int>{1: 0, 2: 0, 3: 0, 4: 0};
          for (var k = desdeQ; k <= i; k++) {
            final q = MotorPrediccion.cuadranteDe(
              int.parse(lista[k].fijos.first),
            );
            conteo[q] = (conteo[q] ?? 0) + 1;
          }
          var dominante = 1;
          for (var q = 2; q <= 4; q++) {
            if ((conteo[q] ?? 0) > (conteo[dominante] ?? 0)) dominante = q;
          }
          cuadranteCasos[ventana] = (cuadranteCasos[ventana] ?? 0) + 1;
          if (MotorPrediccion.cuadranteDe(real) == dominante) {
            cuadranteAciertos[ventana] =
                (cuadranteAciertos[ventana] ?? 0) + 1;
          }
        }

        // Eficiencia por método: ¿acertó su primera predicción? ¿y su top 3?
        for (final resultado in convergencia.metodos) {
          if (resultado.vacio) continue;
          final clave = resultado.metodo.sigla;
          metodoCasos[clave] = (metodoCasos[clave] ?? 0) + 1;
          if (resultado.predicciones.first.fijo == real) {
            metodo1[clave] = (metodo1[clave] ?? 0) + 1;
          }
          if (resultado.predicciones.take(3).any((p) => p.fijo == real)) {
            metodo3[clave] = (metodo3[clave] ?? 0) + 1;
          }
        }
      }
    }

    String pct(int aciertos, int base) =>
        base == 0 ? '—' : '${(aciertos / base * 100).toStringAsFixed(1)}%';

    // ignore: avoid_print
    print('\n===== BACKTEST ($casos cortes) =====');
    // ignore: avoid_print
    print('Top 1:  ${pct(top1, casos)}');
    // ignore: avoid_print
    print('Top 3:  ${pct(top3, casos)}');
    // ignore: avoid_print
    print('Top 5:  ${pct(top5, casos)}');
    // ignore: avoid_print
    print('Top 10: ${pct(top10, casos)}');

    // ignore: avoid_print
    print('\n-- Serie activa (decena) --');
    for (final regla in seriesAciertos.keys) {
      // ignore: avoid_print
      print('$regla: ${pct(seriesAciertos[regla] ?? 0, seriesCasos[regla] ?? 0)}'
          '  (casos ${seriesCasos[regla]})');
    }

    // ignore: avoid_print
    print('\n-- Cuadrante dominante --');
    for (final ventana in cuadranteAciertos.keys) {
      // ignore: avoid_print
      print('ventana $ventana: '
          '${pct(cuadranteAciertos[ventana] ?? 0, cuadranteCasos[ventana] ?? 0)}');
    }

    // ignore: avoid_print
    print('\n-- Métodos (1ª / top 3) --');
    for (final clave in metodoCasos.keys) {
      // ignore: avoid_print
      print('$clave: ${pct(metodo1[clave] ?? 0, metodoCasos[clave] ?? 0)}'
          ' / ${pct(metodo3[clave] ?? 0, metodoCasos[clave] ?? 0)}'
          '  (n ${metodoCasos[clave]})');
    }
    // ignore: avoid_print
    print('\nDuración: ${reloj.elapsed.inSeconds}s');

    expect(casos, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
