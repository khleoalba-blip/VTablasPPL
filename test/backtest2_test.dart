import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/models/sorteo.dart';

/// Compara estrategias simples contra el azar puro sobre el mismo tramo.
/// Sirve para decidir qué mostrar en la app y para no vender humo: si nada
/// supera el 10 %, la app debe decirlo.
void main() {
  final todos = parsearSorteos(
    File('assets/data/sorteos_seed.json').readAsStringSync(),
  );

  test('estrategias vs azar', () {
    final muestras = <({String estado, String turno, int cortes})>[
      (estado: 'FL', turno: 'M', cortes: 200),
      (estado: 'FL', turno: 'E', cortes: 150),
      (estado: 'GA', turno: 'M', cortes: 120),
      (estado: 'NY', turno: 'E', cortes: 100),
    ];

    final aciertos = <String, int>{};
    final casos = <String, int>{};
    var total = 0;

    void suma(String clave, bool acierto) {
      casos[clave] = (casos[clave] ?? 0) + 1;
      if (acierto) aciertos[clave] = (aciertos[clave] ?? 0) + 1;
    }

    for (final muestra in muestras) {
      final lista = todos
          .where((s) => s.state == muestra.estado && s.draw == muestra.turno)
          .toList(growable: false);
      final desde = lista.length - muestra.cortes;
      if (desde < 300) continue;

      final fijos = <int>[for (final s in lista) int.parse(s.fijos.first)];

      for (var i = desde; i < lista.length - 1; i++) {
        final real = fijos[i + 1];
        total++;

        List<int> topPor(Map<int, int> mapa, int cuantos) {
          final orden = mapa.entries.toList()
            ..sort((a, b) {
              final cmp = b.value.compareTo(a.value);
              return cmp != 0 ? cmp : a.key.compareTo(b.key);
            });
          return <int>[for (final e in orden.take(cuantos)) e.key];
        }

        // Calientes: más salidos en los últimos 30.
        final calientes = <int, int>{};
        for (var k = i - 29; k <= i; k++) {
          calientes[fijos[k]] = (calientes[fijos[k]] ?? 0) + 1;
        }
        suma('calientes30', topPor(calientes, 10).contains(real));

        // Fríos: mayor atraso actual.
        final ultimo = <int, int>{};
        for (var k = 0; k <= i; k++) {
          ultimo[fijos[k]] = k;
        }
        final frios = <int, int>{
          for (var f = 0; f < 100; f++) f: i - (ultimo[f] ?? -1),
        };
        suma('frios', topPor(frios, 10).contains(real));

        // Histórico completo: los más frecuentes.
        final historico = <int, int>{};
        for (var k = 0; k <= i; k++) {
          historico[fijos[k]] = (historico[fijos[k]] ?? 0) + 1;
        }
        suma('frecuentes', topPor(historico, 10).contains(real));

        // Solo dobles.
        const dobles = <int>[0, 11, 22, 33, 44, 55, 66, 77, 88, 99];
        suma('dobles', dobles.contains(real));

        // Solo la decena más caliente (10 % esperado por azar).
        final decenas = <int, int>{};
        for (var k = i - 29; k <= i; k++) {
          final d = fijos[k] ~/ 10;
          decenas[d] = (decenas[d] ?? 0) + 1;
        }
        final decenaTop = topPor(decenas, 1).first;
        suma('decenaCaliente', real ~/ 10 == decenaTop);

        // Cuadrante dominante (ventana 50).
        final q = <int, int>{1: 0, 2: 0, 3: 0, 4: 0};
        for (var k = i - 49; k <= i; k++) {
          final f = fijos[k];
          final cuadro = f <= 24 ? 1 : (f <= 49 ? 2 : (f <= 74 ? 3 : 4));
          q[cuadro] = (q[cuadro] ?? 0) + 1;
        }
        var dominante = 1;
        for (var c = 2; c <= 4; c++) {
          if ((q[c] ?? 0) > (q[dominante] ?? 0)) dominante = c;
        }
        final cuadroReal =
            real <= 24 ? 1 : (real <= 49 ? 2 : (real <= 74 ? 3 : 4));
        suma('cuadrante50', cuadroReal == dominante);
      }
    }

    // ignore: avoid_print
    print('\n===== ESTRATEGIAS ($total sorteos) =====');
    final orden = casos.keys.toList()
      ..sort((a, b) =>
          (aciertos[b]! / casos[b]!).compareTo(aciertos[a]! / casos[a]!));
    for (final clave in orden) {
      final pct = aciertos[clave]! / casos[clave]! * 100;
      // ignore: avoid_print
      print('${clave.padRight(16)} ${pct.toStringAsFixed(1)}%'
          '  (n ${casos[clave]})');
    }

    expect(total, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
