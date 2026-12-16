import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/colores.dart';
import 'package:vtablasppl/models/sorteo.dart';

Sorteo _sorteo(int dia, String fijo) => Sorteo(
      date: '${dia.toString().padLeft(2, '0')}/05/26',
      state: 'FL',
      draw: 'M',
      numbers: '${fijo[0]}-${fijo[0]}-${fijo[1]}',
      fijos: <String>[fijo, '${fijo[1]}${fijo[0]}'],
    );

void main() {
  test('cada dígito tiene su color', () {
    expect(ColorLoteria.deDigito('0'), ColorLoteria.amarillo);
    expect(ColorLoteria.deDigito('5'), ColorLoteria.amarillo);
    expect(ColorLoteria.deDigito('1'), ColorLoteria.morado);
    expect(ColorLoteria.deDigito('6'), ColorLoteria.morado);
    expect(ColorLoteria.deDigito('2'), ColorLoteria.verde);
    expect(ColorLoteria.deDigito('7'), ColorLoteria.verde);
    expect(ColorLoteria.deDigito('3'), ColorLoteria.rojo);
    expect(ColorLoteria.deDigito('8'), ColorLoteria.rojo);
    expect(ColorLoteria.deDigito('4'), ColorLoteria.azul);
    expect(ColorLoteria.deDigito('9'), ColorLoteria.azul);
  });

  test('la secuencia plana usa 2 colores por fijo y 3 por número', () {
    final sorteos = <Sorteo>[_sorteo(1, '23'), _sorteo(2, '45')];
    expect(MotorColores.secuenciaPlana(sorteos, fijos: true).length, 4);
    expect(MotorColores.secuenciaPlana(sorteos, fijos: false).length, 6);
  });

  test('predice los dos colores siguientes y cuenta repeticiones', () {
    const rojo = ColorLoteria.rojo;
    const azul = ColorLoteria.azul;
    const verde = ColorLoteria.verde;

    final plano = <ColorLoteria>[
      rojo, azul, verde,
      rojo, azul, verde,
      rojo, azul, verde,
    ];

    final resultado = MotorColores.predecir(
      plano: plano,
      secuencia: const <ColorLoteria>[rojo, azul],
      salto: 2,
      inverso: false,
    );

    expect(resultado.length, 1);
    expect(resultado.first.siguientes, const <ColorLoteria>[verde, rojo]);
    expect(resultado.first.frecuencia, 2);
  });

  test('los patrones resumen posición, sugerencia y rotaciones', () {
    final sorteos = <Sorteo>[
      _sorteo(1, '23'), // rojo, rojo
      _sorteo(2, '23'),
      _sorteo(3, '23'),
      _sorteo(4, '45'), // azul, azul
    ];

    final patrones = MotorColores.patrones(sorteos, fijos: true);

    expect(patrones.totalSorteos, 4);
    expect(patrones.porPosicion[0][ColorLoteria.verde], 3);
    expect(patrones.porPosicion[1][ColorLoteria.rojo], 3);
    expect(patrones.sugerencia.length, 2);
    expect(patrones.rotaciones, isNotEmpty);
    expect(patrones.repeticionesCiclicas, greaterThanOrEqualTo(0));
  });
}
