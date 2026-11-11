import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/logic/predictor.dart';
import 'package:vtablasppl/models/regla_color.dart';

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

  test('el predictor con la base completa responde rápido', () {
    final datos = parsearSorteos(crudo);

    final reloj = Stopwatch()..start();
    final prediccion = Predictor(
      datos: datos,
      reglas: const <ReglaColor>[],
      estado: 'FL',
    ).calcular();
    reloj.stop();

    // ignore: avoid_print
    print('predictor FL: ${reloj.elapsedMilliseconds} ms');

    expect(prediccion, isNotNull);
    expect(prediccion!.fMidday.length, 2);
    expect(prediccion.fEvening.length, 2);
    // Con el bucle O(n²) anterior esto tardaba minutos.
    expect(reloj.elapsedMilliseconds, lessThan(5000));
  });
}
