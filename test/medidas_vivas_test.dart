import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/medidas_vivas.dart';
import 'package:vtablasppl/logic/prediccion.dart';

List<CuadranteMedido> _referencia(
  List<int> fijos, {
  required List<int> ventanas,
  required int maxCortes,
}) {
  final salida = <CuadranteMedido>[];
  for (final ventana in ventanas) {
    if (fijos.length <= ventana + 50) continue;
    final desde = math.max(ventana, fijos.length - maxCortes);
    var aciertos = 0;
    var cortes = 0;
    for (var t = desde; t < fijos.length; t++) {
      final conteo = List<int>.filled(4, 0);
      for (var j = t - ventana; j < t; j++) {
        conteo[MotorPrediccion.cuadranteDe(fijos[j]) - 1]++;
      }
      var dominante = 1;
      for (var q = 2; q <= 4; q++) {
        if (conteo[q - 1] > conteo[dominante - 1]) dominante = q;
      }
      cortes++;
      if (MotorPrediccion.cuadranteDe(fijos[t]) == dominante) aciertos++;
    }
    final p = aciertos / cortes;
    final se = math.sqrt(p * (1 - p) / cortes);
    final z = se == 0 ? 0.0 : (p - 0.25) / se;
    salida.add(
      CuadranteMedido(
        ventana: ventana,
        cortes: cortes,
        acierto: p * 100,
        z: z.toDouble(),
      ),
    );
  }
  return salida;
}

void main() {
  test('la ventana deslizante conserva exactamente el cálculo anterior', () {
    final fijos = List<int>.generate(
      2800,
      (i) => (i * i + i * 17 + (i ~/ 7) * 13 + 29) % 100,
    );
    const ventanas = <int>[20, 30, 50, 100, 200];
    const maxCortes = 1700;

    final esperado = _referencia(
      fijos,
      ventanas: ventanas,
      maxCortes: maxCortes,
    );
    final actual = medirCuadrantes(
      fijos,
      ventanas: ventanas,
      maxCortes: maxCortes,
    );

    expect(actual.length, esperado.length);
    for (var i = 0; i < esperado.length; i++) {
      expect(actual[i].ventana, esperado[i].ventana);
      expect(actual[i].cortes, esperado[i].cortes);
      expect(actual[i].acierto, closeTo(esperado[i].acierto, 1e-10));
      expect(actual[i].z, closeTo(esperado[i].z, 1e-10));
    }
  });

  test('respeta los cortes recientes cuando maxCortes limita la muestra', () {
    final fijos = List<int>.generate(900, (i) => (i * 37 + 11) % 100);
    final esperado = _referencia(
      fijos,
      ventanas: const <int>[20, 30, 50],
      maxCortes: 75,
    );
    final actual = medirCuadrantes(
      fijos,
      ventanas: const <int>[20, 30, 50],
      maxCortes: 75,
    );

    expect(actual.map((m) => m.cortes), esperado.map((m) => m.cortes));
    for (var i = 0; i < esperado.length; i++) {
      expect(actual[i].acierto, closeTo(esperado[i].acierto, 1e-10));
      expect(actual[i].z, closeTo(esperado[i].z, 1e-10));
    }
  });
}
