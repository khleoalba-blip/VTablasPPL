import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/logic/prediccion.dart';

void main() {
  final archivo = File('assets/data/sorteos_seed.json');
  final crudo = archivo.readAsStringSync();
  test('la semilla completa se parsea y queda ordenada', () {
    expect(archivo.existsSync(), isTrue);
    expect(crudo.length, greaterThan(1000000));

    final reloj = Stopwatch()..start();
    final datos = parsearSorteos(crudo);
    reloj.stop();

    // ignore: avoid_print
    print('semilla: ${datos.length} sorteos en ${reloj.elapsedMilliseconds} ms');

    expect(datos.length, greaterThan(60000));

    final anios = datos.map((s) => s.anio).toSet().toList()..sort();
    expect(anios.first, 1988);
    expect(anios.last, greaterThanOrEqualTo(2025));

    var sinFijos = 0;
    var fechasInvalidas = 0;
    var fueraDeOrden = 0;
    for (var i = 0; i < datos.length; i++) {
      final sorteo = datos[i];
      if (sorteo.fijos.length < 2) sinFijos++;
      if (!sorteo.fechaValida) fechasInvalidas++;
      if (i > 0 && sorteo.orden < datos[i - 1].orden) fueraDeOrden++;
    }

    expect(sinFijos, 0, reason: 'registros sin los dos fijos');
    expect(fechasInvalidas, 0, reason: 'fechas que no son dd/MM/aa');
    expect(fueraDeOrden, 0, reason: 'la lista no quedó ordenada por fecha');
  });

  test('el motor de predicción con la base completa responde rápido', () {
    final datos = parsearSorteos(crudo);

    final reloj = Stopwatch()..start();
    final convergencia = MotorPrediccion(datos: datos)
        .calcular(estado: 'FL', turno: 'M');
    reloj.stop();

    // ignore: avoid_print
    print('prediccion FL M: ${reloj.elapsedMilliseconds} ms · '
        'top ${convergencia.top.length} · combinaciones '
        '${convergencia.combinaciones}');

    expect(convergencia.top, isNotEmpty);
    expect(convergencia.combinaciones, greaterThan(0));
    expect(convergencia.combinaciones, lessThanOrEqualTo(15));
    // Con el bucle O(n²) de la versión anterior esto tardaba minutos.
    expect(reloj.elapsedMilliseconds, lessThan(5000));
  });
}
