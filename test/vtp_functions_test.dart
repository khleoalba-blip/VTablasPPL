import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_language.dart';

void main() {
  const interprete = VtpInterprete();
  final contexto = VtpContexto(casillas: <String, VtpValor>{
    'A1': VtpValor.fijo('03'),
    'B1': VtpValor.fijo('77'),
    'C1': VtpValor.entero(8),
    'D1': VtpValor.entero(9),
    'E1': VtpValor.fecha(DateTime(2026, 12, 13)), // domingo
  });

  VtpValor ejecutar(VtpFuncion funcion, String referencia) =>
      interprete.evaluar(VtpLlamada(funcion, VtpReferencia(referencia)), contexto);

  group('Funciones numéricas VTP', () {
    test('extrae decena y terminal sin perder ceros iniciales', () {
      expect(ejecutar(VtpFuncion.decena, 'A1').valor, '0');
      expect(ejecutar(VtpFuncion.terminal, 'A1').valor, '3');
      expect(ejecutar(VtpFuncion.decena, 'A1').tipo, VtpTipoDato.digito);
    });

    test('reconoce dígito y pareja', () {
      expect(ejecutar(VtpFuncion.esDigito, 'C1').valor, true);
      expect(ejecutar(VtpFuncion.esPareja, 'B1').valor, true);
      expect(ejecutar(VtpFuncion.esPareja, 'A1').valor, false);
    });

    test('evalúa par, impar y suma de cifras', () {
      expect(ejecutar(VtpFuncion.esPar, 'C1').valor, true);
      expect(ejecutar(VtpFuncion.esImpar, 'D1').valor, true);
      expect(ejecutar(VtpFuncion.sumaCifras, 'A1').valor, 3);
      expect(ejecutar(VtpFuncion.sumaCifras, 'B1').valor, 14);
    });

    test('rechaza tipos incompatibles para funciones numéricas', () {
      // Un entero entre 0 y 99 se interpreta como fijo de dos cifras:
      // 8 equivale a 08, por lo que su decena es 0.
      expect(ejecutar(VtpFuncion.decena, 'C1').valor, '0');
      expect(() => ejecutar(VtpFuncion.esPareja, 'E1'),
          throwsA(isA<VtpError>()));
    });
  });

  group('Funciones de calendario VTP', () {
    test('usa semana de domingo a sábado y día de semana domingo=1', () {
      expect(ejecutar(VtpFuncion.diaSemana, 'E1').valor, 1);
      expect(ejecutar(VtpFuncion.diaMes, 'E1').valor, 13);
      expect(ejecutar(VtpFuncion.mes, 'E1').valor, 12);
    });

    test('calcula semana del año con la misma convención del proyecto', () {
      expect(ejecutar(VtpFuncion.semanaAnio, 'E1').valor, 50);
    });

    test('rechaza funciones de calendario sobre valores no fecha', () {
      expect(() => ejecutar(VtpFuncion.diaMes, 'A1'),
          throwsA(isA<VtpError>()));
    });
  });
}
