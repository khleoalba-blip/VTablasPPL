import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/logic/prediccion.dart';
import 'package:vtablasppl/models/sorteo.dart';

void main() {
  test('ejemplo FL Midday: 2 años vs historial completo', () {
    final todos = parsearSorteos(
      File('assets/data/sorteos_seed.json').readAsStringSync(),
    );

    final flm = todos.where((s) => s.state == 'FL' && s.draw == 'M').toList();
    final ultimo = flm.last;

    void mostrar(String titulo, List<Sorteo> datos) {
      final serie = datos
          .where((s) => s.state == 'FL' && s.draw == 'M')
          .toList();

      // ignore: avoid_print
      print('\n########## $titulo ##########');
      // ignore: avoid_print
      print('Serie: ${serie.length} sorteos · '
          '${serie.first.date} → ${serie.last.date}');
      // ignore: avoid_print
      print('Últimos 4 fijos: '
          '${serie.skip(serie.length - 4).map((s) => s.fijos.first).join(', ')}');

      final convergencia =
          MotorPrediccion(datos: datos).calcular(estado: 'FL', turno: 'M');

      for (final metodo in MetodoPrediccion.values) {
        for (final tamanio in <int>[4, 3, 2]) {
          final r = convergencia.metodos.firstWhere(
            (x) => x.metodo == metodo && x.tamanio == tamanio,
          );
          // ignore: avoid_print
          print('\n-- ${metodo.sigla} · sec $tamanio ${r.entrada} --');
          if (r.vacio) {
            // ignore: avoid_print
            print('   sin coincidencias');
            continue;
          }
          for (final c in r.coincidencias.take(8)) {
            // ignore: avoid_print
            print('   ${c.fechaSecuencia} → ${c.fechaPredicha}: '
                '${c.etiqueta} (peso ${c.peso})');
          }
          // ignore: avoid_print
          print('   ${r.observaciones} obs · top: '
              '${r.predicciones.take(5).map((p) => "${p.etiqueta}(${p.frecuencia})").join(', ')}');
        }
      }

      // ignore: avoid_print
      print('\n=== Convergencia ===');
      // ignore: avoid_print
      print('Top: ${convergencia.top.map((f) => "${f.etiqueta}(${f.frecuencia})").join(', ')}');
      // ignore: avoid_print
      // ignore: avoid_print
      print('Cuadrante dominante: Q${convergencia.cuadranteDominante}');
      // ignore: avoid_print
      print('Series activas: '
          '${convergencia.seriesActivas.map((x) => x.rango).join(", ")}');
      // ignore: avoid_print
      print('Alertas: '
          '${convergencia.alertas.map((x) => x.titulo).join(" | ")}');
      print('Decenas: ${convergencia.decenas.map((d) => "${d.digito}(${d.frecuencia})").join(', ')} · '
          'Terminales: ${convergencia.terminales.map((d) => "${d.digito}(${d.frecuencia})").join(', ')}');
    }

    final limite = DateTime(ultimo.anio - 2, ultimo.mes, ultimo.dia);
    final dosAnios = todos
        .where((s) =>
            s.state == 'FL' && s.fecha != null && !s.fecha!.isBefore(limite))
        .toList();

    mostrar('ÚLTIMOS 2 AÑOS', dosAnios);
    mostrar('HISTORIAL COMPLETO', todos);

    expect(flm.length, greaterThan(6000));
  });
}
