import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_language.dart';

void main() {
  const interprete = VtpInterprete();

  group('Valores VTP', () {
    test('conserva ceros iniciales en fijos y dígitos', () {
      final contexto = VtpContexto(
        casillas: <String, VtpValor>{'A2': VtpValor.fijo('03')},
      );

      expect(contexto.resolver('A2').valor, '03');
      expect(contexto.resolver('A2.1').valor, '0');
      expect(contexto.resolver('A2.2').valor, '3');
    });

    test('rechaza referencias y valores mal formados', () {
      expect(() => VtpValor.fijo('3'), throwsA(isA<VtpError>()));
      expect(() => VtpValor.digito('12'), throwsA(isA<VtpError>()));
      expect(
        () => VtpContexto(casillas: {}).resolver('H2'),
        throwsA(isA<VtpError>()),
      );
    });
  });

  group('Intérprete VTP', () {
    final contexto = VtpContexto(
      casillas: <String, VtpValor>{
        'A2': VtpValor.fijo('23'),
        'B2': VtpValor.entero(7),
      },
    );

    test('evalúa operaciones matemáticas y conserva enteros', () {
      final suma = VtpBinaria(
        const VtpReferencia('A2.1'),
        VtpOperador.sumar,
        const VtpReferencia('B2'),
      );
      final resultado = interprete.evaluar(suma, contexto);

      expect(resultado.tipo, VtpTipoDato.entero);
      expect(resultado.valor, 9);
    });

    test('evalúa división como decimal', () {
      final division = VtpBinaria(
        const VtpConstante(VtpValor.entero(5)),
        VtpOperador.dividir,
        const VtpConstante(VtpValor.entero(2)),
      );

      final resultado = interprete.evaluar(division, contexto);
      expect(resultado.tipo, VtpTipoDato.decimal);
      expect(resultado.valor, 2.5);
    });

    test('evalúa comparaciones y condiciones', () {
      final condicion = VtpBinaria(
        const VtpReferencia('A2.2'),
        VtpOperador.mayor,
        const VtpConstante(VtpValor.entero(1)),
      );
      final expresion = VtpCondicional(
        condicion: condicion,
        siVerdadero: const VtpConstante(VtpValor.entero(100)),
        siFalso: const VtpConstante(VtpValor.entero(0)),
      );

      expect(interprete.evaluar(expresion, contexto).valor, 100);
    });

    test('aplica cortocircuito lógico', () {
      final expresion = VtpBinaria(
        const VtpConstante(VtpValor.logico(false)),
        VtpOperador.y,
        const VtpReferencia('Z99'),
      );

      expect(interprete.evaluar(expresion, contexto).valor, false);
    });

    test('rechaza división entre cero y tipos incompatibles', () {
      final division = VtpBinaria(
        const VtpReferencia('B2'),
        VtpOperador.dividir,
        const VtpConstante(VtpValor.entero(0)),
      );
      final sumaInvalida = VtpBinaria(
        const VtpReferencia('A2'),
        VtpOperador.sumar,
        const VtpReferencia('B2'),
      );

      expect(
        () => interprete.evaluar(division, contexto),
        throwsA(isA<VtpError>()),
      );
      expect(
        () => interprete.evaluar(sumaInvalida, contexto),
        throwsA(isA<VtpError>()),
      );
    });
  });
}
