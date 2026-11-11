import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/actualizador.dart';

void main() {
  group('Actualizador.aniosObjetivo', () {
    final actual = DateTime.now().year;

    test('con la base al día solo descarga el año actual', () {
      expect(Actualizador.aniosObjetivo(actual), <int>[actual]);
    });

    test('nunca pide años futuros', () {
      expect(Actualizador.aniosObjetivo(actual + 5), <int>[actual]);
    });

    test('completa los años intermedios hasta el actual', () {
      expect(
        Actualizador.aniosObjetivo(actual - 2),
        <int>[actual - 2, actual - 1, actual],
      );
    });

    test('una base vacía arranca en 1988', () {
      expect(Actualizador.aniosObjetivo(0).first, 1988);
      expect(Actualizador.aniosObjetivo(0).last, actual);
    });
  });
}
