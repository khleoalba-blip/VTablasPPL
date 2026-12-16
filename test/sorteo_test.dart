import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/models/sorteo.dart';

void main() {
  group('Sorteo', () {
    test('convierte dd/MM/aa a DateTime', () {
      final sorteo = Sorteo(
        date: '09/11/26',
        state: 'FL',
        draw: 'M',
        numbers: '1-2-3',
        fijos: <String>['23', '32'],
      );
      expect(sorteo.fecha, DateTime(2026, 11, 9));
      expect(sorteo.anio, 2026);
      expect(sorteo.mes, 11);
      expect(sorteo.dia, 9);
      expect(sorteo.orden, 20261109);
    });

    test('clave única por fecha, estado y turno', () {
      final sorteo = Sorteo(
        date: '01/01/25',
        state: 'GA',
        draw: 'N',
        numbers: '4-5-6',
        fijos: <String>['56', '65'],
      );
      expect(sorteo.clave, '01/01/25-GA-N');
      expect(sorteo.clavePrioridad, 'GA_N');
    });

    test('reconstruye los fijos si el JSON no los trae', () {
      final sorteo = Sorteo.fromJson(<String, dynamic>{
        'date': '02/02/26',
        'state': 'NY',
        'draw': 'E',
        'numbers': '7-0-9',
      });
      expect(sorteo, isNotNull);
      expect(sorteo!.fijos, <String>['09', '90']);
    });

    test('ignora registros inválidos', () {
      expect(Sorteo.fromJson(<String, dynamic>{'date': 'x'}), isNull);
      expect(
        Sorteo.fromJson(<String, dynamic>{
          'date': '02-02-26',
          'state': 'NY',
          'draw': 'E',
          'numbers': '7-0-9',
        }),
        isNull,
      );
      expect(Sorteo.listaDesdeJson(<dynamic>[]), isEmpty);
    });
  });
}
