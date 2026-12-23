import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_engine.dart';
import 'package:vtablasppl/logic/vtp_language.dart';

void main() {
  const motor = VtpMotorEvaluacion();

  group('Motor de evaluación VTP por aparición', () {
    test('evalúa el mismo AST con los datos propios de cada coincidencia', () {
      final apariciones = [
        VtpContexto(casillas: {'D4': VtpValor.fijo('82')},
            referenciasRelativas: {'A2': 'D4'}),
        VtpContexto(casillas: {'F6': VtpValor.fijo('19')},
            referenciasRelativas: {'A2': 'F6'}),
      ];

      final resultados = motor.evaluar(
        const VtpReferencia('A2.1'),
        apariciones,
      );

      expect(resultados.total, 2);
      expect(resultados.errores, 0);
      expect(resultados.resultados.map((r) => r.valor!.valor), ['8', '1']);
      expect(resultados.resultados.map((r) => r.indice), [1, 2]);
    });

    test('una referencia ausente no detiene la evaluación de las demás', () {
      final apariciones = [
        VtpContexto(casillas: const {}),
        VtpContexto(casillas: {'A2': VtpValor.fijo('07')}),
        VtpContexto(casillas: {'A2': VtpValor.fijo('35')}),
      ];

      final resultados = motor.evaluar(
        const VtpReferencia('A2.2'),
        apariciones,
      );

      expect(resultados.total, 3);
      expect(resultados.exitosas, 2);
      expect(resultados.errores, 1);
      expect(resultados.resultados[0].error, isNotNull);
      expect(resultados.resultados[1].valor!.valor, '7');
      expect(resultados.resultados[2].valor!.valor, '5');
    });

    test('condiciones separan aceptadas, rechazadas y errores', () {
      final apariciones = [
        VtpContexto(casillas: {'A2': VtpValor.entero(8)}),
        VtpContexto(casillas: {'A2': VtpValor.entero(3)}),
        VtpContexto(casillas: const {}),
      ];
      final condicion = VtpBinaria(
        const VtpReferencia('A2'),
        VtpOperador.mayorIgual,
        VtpConstante(VtpValor.entero(5)),
      );

      final resultados = motor.evaluarCondiciones(condicion, apariciones);

      expect(resultados.aceptadas, 1);
      expect(resultados.rechazadas, 1);
      expect(resultados.errores, 1);
      expect(resultados.resultados.map((r) => r.condicion),
          [true, false, null]);
    });

    test('una expresión no lógica no se acepta como condición', () {
      final resultados = motor.evaluarCondiciones(
        VtpConstante(VtpValor.entero(12)),
        [VtpContexto(casillas: const {})],
      );

      expect(resultados.aceptadas, 0);
      expect(resultados.rechazadas, 0);
      expect(resultados.errores, 1);
      expect(resultados.resultados.single.error,
          contains('debe producir verdadero o falso'));
    });

    test('un lote vacío produce estadísticas vacías', () {
      final resultados = motor.evaluar(
        VtpConstante(VtpValor.entero(1)),
        const <VtpContexto>[],
      );

      expect(resultados.total, 0);
      expect(resultados.aceptadas, 0);
      expect(resultados.errores, 0);
    });

    test('la evaluación general conserva resultados numéricos sin clasificarlos', () {
      final resultados = motor.evaluar(
        VtpConstante(VtpValor.entero(42)),
        [VtpContexto(casillas: const {})],
      );

      expect(resultados.exitosas, 1);
      expect(resultados.resultados.single.valor!.valor, 42);
      expect(resultados.resultados.single.condicion, isNull);
      expect(resultados.aceptadas, 0);
      expect(resultados.rechazadas, 0);
    });
  });
}
