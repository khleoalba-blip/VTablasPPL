import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/models/sorteo.dart';

void main() {
  group('fusionarSorteos', () {
    test('la base local gana sobre la semilla y se agregan los nuevos', () {
      final semilla = <Sorteo>[
        Sorteo(
          date: '01/01/25',
          state: 'FL',
          draw: 'M',
          numbers: '1-1-1',
          fijos: <String>['11', '11'],
        ),
        Sorteo(
          date: '02/01/25',
          state: 'FL',
          draw: 'M',
          numbers: '2-2-2',
          fijos: <String>['22', '22'],
        ),
      ];
      final local = <Sorteo>[
        // mismo sorteo, número corregido por el usuario
        Sorteo(
          date: '02/01/25',
          state: 'FL',
          draw: 'M',
          numbers: '3-3-3',
          fijos: <String>['33', '33'],
        ),
        // sorteo que no estaba en la semilla
        Sorteo(
          date: '03/01/25',
          state: 'FL',
          draw: 'M',
          numbers: '4-4-4',
          fijos: <String>['44', '44'],
        ),
      ];

      final resultado = fusionarSorteos(semilla, local);

      expect(resultado.length, 3);
      expect(resultado.first.date, '01/01/25');
      expect(resultado.last.date, '03/01/25');
      expect(
        resultado.firstWhere((s) => s.date == '02/01/25').numbers,
        '3-3-3',
        reason: 'la corrección local debe conservarse',
      );
    });

    test('no duplica registros idénticos', () {
      final lista = <Sorteo>[
        Sorteo(
          date: '01/01/25',
          state: 'GA',
          draw: 'E',
          numbers: '5-5-5',
          fijos: <String>['55', '55'],
        ),
      ];
      final resultado = fusionarSorteos(lista, lista);
      expect(resultado.length, 1);
    });
  });
}
