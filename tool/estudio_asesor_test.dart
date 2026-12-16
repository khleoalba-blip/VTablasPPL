// Muestra el estudio del asesor con la data real (solo para revisar a mano).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/asesor.dart';
import 'package:vtablasppl/models/sorteo.dart';

void main() {
  test('estudio real', () {
    final crudo =
        jsonDecode(File('assets/data/sorteos_seed.json').readAsStringSync());
    final datos = <Sorteo>[
      for (final item in (crudo as List))
        if (Sorteo.fromJson(Map<String, dynamic>.from(item as Map)) != null)
          Sorteo.fromJson(Map<String, dynamic>.from(item))!,
    ];
    print('sorteos=${datos.length}');
    for (final turno in <String>['M', 'E', 'N']) {
      final a = asesorar(datos: datos, estado: 'FL', turno: turno);
      print('--- FL $turno | ${a.totalSorteos} | ${a.periodo}');
      print('fuentes=${a.fuentes} cuadrante=${a.cuadrante} '
          'decena=${a.decena} terminal=${a.terminal}');
      for (final f in a.top.take(6)) {
        print('  ${f.etiqueta} p=${f.puntaje.toStringAsFixed(2)} '
            '${f.fuentes}f [${f.razones.join(', ')}]');
      }
    }
  });
}
