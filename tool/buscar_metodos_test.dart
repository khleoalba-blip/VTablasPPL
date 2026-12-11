// Corre el buscador de métodos sobre el histórico real.
//
//     flutter test tool/buscar_metodos_test.dart
//
// No tiene pruebas: es un generador de informe. Imprime lo que encuentra en
// tres ventanas para poder comparar lo que se gana y lo que se pierde al
// recortar los datos.
@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/logic/backtest.dart';
import 'package:vtablasppl/logic/descubrimiento.dart';
import 'package:vtablasppl/logic/ventana.dart';

String _signo(double v, int decimales) {
  final s = v >= 0 ? '+' : '−';
  return '$s${v.abs().toStringAsFixed(decimales)}';
}

void _informe(String titulo, ResultadoBusqueda r) {
  stdout.writeln('');
  stdout.writeln('=== $titulo ===');
  stdout.writeln(
    'cortes: ${r.cortes} + ${r.cortesConfirmacion} de confirmación · '
    'series: ${r.series} · pruebas: ${r.pruebas}',
  );
  stdout.writeln(
    'puede ver diferencias de '
    '${r.poder1.excesoDetectable.toStringAsFixed(2)} puntos en el 1.º fijo y '
    '${r.poder10.excesoDetectable.toStringAsFixed(2)} en los 10 primeros',
  );
  stdout.writeln(
    'media z: ${_signo(r.mediaZ, 2)} · desviación: ${r.desviacionZ.toStringAsFixed(2)} '
    '· max |z|: ${r.maximoZ.toStringAsFixed(2)} · p del conjunto: '
    '${r.pFamiliar.toStringAsFixed(3)}',
  );
  stdout.writeln('supervivientes: ${r.supervivientes}');
  stdout.writeln('');
  stdout.writeln(
    '${'método'.padRight(22)} ${'1.º'.padLeft(7)} ${'z'.padLeft(7)} '
    '${'10 primeros'.padLeft(11)} ${'z'.padLeft(7)} ${'q'.padLeft(7)} '
    '${'conf. z'.padLeft(8)}',
  );
  final lista = List<Candidato>.from(r.candidatos)
    ..sort((a, b) => b.z10.abs().compareTo(a.z10.abs()));
  for (final c in lista.take(12)) {
    stdout.writeln(
      '${c.hipotesis.nombre.padRight(22)} '
      '${(c.tasa1.toStringAsFixed(2) + '%').padLeft(7)} '
      '${_signo(c.z1, 2).padLeft(7)} '
      '${(c.tasa10.toStringAsFixed(2) + '%').padLeft(11)} '
      '${_signo(c.z10, 2).padLeft(7)} '
      '${c.q1.toStringAsFixed(3).padLeft(7)} '
      '${_signo(c.z10Confirmacion, 2).padLeft(8)}',
    );
  }
  stdout.writeln('');
  stdout.writeln('veredicto: ${r.veredicto}');
}

void main() {
  test('informe del buscador', () {
    final datos = parsearSorteos(
      File('assets/data/sorteos_seed.json').readAsStringSync(),
    );
    final series = construirSeries(datos);
    final ultimo = ultimoAnioDe(series);
    stdout.writeln('sorteos: ${datos.length} · series: ${series.length} · '
        'último año: $ultimo');

    final reloj = Stopwatch()..start();

    _informe(
      'Todo el histórico',
      buscarMetodos(series, config: const ConfiguracionBusqueda()),
    );
    stdout.writeln('(${reloj.elapsed.inSeconds} s)');

    _informe(
      'Últimos 5 años',
      buscarMetodos(
        series,
        config: ConfiguracionBusqueda(
          ventana: VentanaAnios.ultimos(ultimo, 5),
        ),
      ),
    );

    _informe(
      'Año actual y anterior',
      buscarMetodos(
        series,
        config: ConfiguracionBusqueda(
          ventana: VentanaAnios.actualYAnterior(ultimo),
        ),
      ),
    );

    reloj.stop();
    stdout.writeln('');
    stdout.writeln('total: ${reloj.elapsed.inSeconds} s');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
