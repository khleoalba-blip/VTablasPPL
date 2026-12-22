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
      expect(() => VtpContexto(casillas: {}).resolver('H2'),
          throwsA(isA<VtpError>()));
    });
  });

  group('Repeticiones VTP', () {
    test('repite una expresión usando índice local de 1 a N', () {
      final expresion = VtpRepetir(
        veces: 4,
        expresion: VtpBinaria(
          const VtpIndiceRepeticion(),
          VtpOperador.multiplicar,
          VtpConstante(VtpValor.entero(3)),
        ),
      );
      final resultado = interprete.evaluar(
        expresion,
        VtpContexto(casillas: const {}),
      );
      expect(resultado.tipo, VtpTipoDato.lista);
      final valores = resultado.valor as List<VtpValor>;
      expect(valores.map((v) => v.valor), [3, 6, 9, 12]);
    });

    test('cuenta condiciones verdaderas de una repetición', () {
      final expresion = VtpLlamada(
        VtpFuncion.contarVerdaderos,
        VtpRepetir(
          veces: 5,
          expresion: VtpBinaria(
            const VtpIndiceRepeticion(),
            VtpOperador.mayor,
            VtpConstante(VtpValor.entero(2)),
          ),
        ),
      );
      expect(interprete.evaluar(expresion, VtpContexto(casillas: const {})).valor, 3);
    });

    test('rechaza repeticiones fuera del límite seguro', () {
      expect(
        () => interprete.evaluar(
          VtpRepetir(veces: 1001, expresion: VtpConstante(VtpValor.entero(1))),
          VtpContexto(casillas: const {}),
        ),
        throwsA(isA<VtpError>()),
      );
    });

    test('el índice no está disponible fuera de repetir', () {
      expect(
        () => interprete.evaluar(
          const VtpIndiceRepeticion(),
          VtpContexto(casillas: const {}),
        ),
        throwsA(isA<VtpError>()),
      );
    });
  });

  group('Intérprete VTP', () {
    final contexto = VtpContexto(casillas: <String, VtpValor>{
      'A2': VtpValor.fijo('23'),
      'B2': VtpValor.entero(7),
    });

    test('evalúa operaciones matemáticas y conserva enteros', () {
      final expresion = VtpBinaria(
        const VtpReferencia('A2.1'),
        VtpOperador.sumar,
        const VtpReferencia('B2'),
      );
      final resultado = interprete.evaluar(expresion, contexto);
      expect(resultado.tipo, VtpTipoDato.entero);
      expect(resultado.valor, 9);
    });

    test('evalúa división como decimal', () {
      final expresion = VtpBinaria(
        VtpConstante(VtpValor.entero(5)),
        VtpOperador.dividir,
        VtpConstante(VtpValor.entero(2)),
      );
      final resultado = interprete.evaluar(expresion, contexto);
      expect(resultado.tipo, VtpTipoDato.decimal);
      expect(resultado.valor, 2.5);
    });

    test('evalúa comparaciones y condiciones', () {
      final condicion = VtpBinaria(
        const VtpReferencia('A2.2'),
        VtpOperador.mayor,
        VtpConstante(VtpValor.entero(1)),
      );
      final expresion = VtpCondicional(
        condicion: condicion,
        siVerdadero: VtpConstante(VtpValor.entero(100)),
        siFalso: VtpConstante(VtpValor.entero(0)),
      );
      expect(interprete.evaluar(expresion, contexto).valor, 100);
    });

    test('aplica cortocircuito lógico', () {
      final expresion = VtpBinaria(
        VtpConstante(VtpValor.logico(false)),
        VtpOperador.y,
        const VtpReferencia('Z99'),
      );
      expect(interprete.evaluar(expresion, contexto).valor, false);
    });

    test('rechaza división entre cero y tipos incompatibles', () {
      final division = VtpBinaria(
        const VtpReferencia('B2'),
        VtpOperador.dividir,
        VtpConstante(VtpValor.entero(0)),
      );
      final sumaInvalida = VtpBinaria(
        VtpConstante(VtpValor.logico(true)),
        VtpOperador.sumar,
        const VtpReferencia('B2'),
      );
      expect(() => interprete.evaluar(division, contexto),
          throwsA(isA<VtpError>()));
      expect(() => interprete.evaluar(sumaInvalida, contexto),
          throwsA(isA<VtpError>()));
      // Los fijos de las casillas sí son numéricos: es lo que usa «c1 + c3 = c5».
      final sumaFijos = VtpBinaria(
        const VtpReferencia('A2'),
        VtpOperador.sumar,
        const VtpReferencia('B2'),
      );
      expect(interprete.evaluar(sumaFijos, contexto).valor, 30);
    });
  });
  group('Funciones numéricas y de calendario VTP', () {
    test('evalúa funciones numéricas sobre fijos y dígitos', () {
      final contexto = VtpContexto(
        casillas: {'A1': VtpValor.fijo('08')},
      );
      expect(interprete.evaluar(
        const VtpLlamada(VtpFuncion.decena, VtpReferencia('A1')),
        contexto,
      ).valor, '0');
      expect(interprete.evaluar(
        const VtpLlamada(VtpFuncion.terminal, VtpReferencia('A1')),
        contexto,
      ).valor, '8');
      expect(interprete.evaluar(
        const VtpLlamada(VtpFuncion.sumaCifras, VtpReferencia('A1')),
        contexto,
      ).valor, 8);
      expect(interprete.evaluar(
        VtpLlamada(VtpFuncion.esPar,
          VtpConstante(VtpValor.entero(8))),
        contexto,
      ).valor, true);
    });

    test('extrae día de semana, día del mes, mes y semana del año', () {
      final contexto = VtpContexto(
        casillas: const {},
        fecha: DateTime(2026, 12, 15),
      );
      VtpValor calendario(VtpFuncion funcion) => interprete.evaluar(
        VtpLlamada(funcion,
          const VtpReferenciaCampo(VtpCampoContexto.fecha)),
        contexto,
      );
      expect(calendario(VtpFuncion.diaSemana).valor, 3);
      expect(calendario(VtpFuncion.diaMes).valor, 15);
      expect(calendario(VtpFuncion.mes).valor, 12);
      expect(calendario(VtpFuncion.semanaAnio).valor, 50);
    });

    test('rechaza función de calendario si falta la fecha', () {
      expect(
        () => interprete.evaluar(
          const VtpLlamada(
            VtpFuncion.diaMes,
            VtpReferenciaCampo(VtpCampoContexto.fecha),
          ),
          VtpContexto(casillas: const {}),
        ),
        throwsA(isA<VtpError>()),
      );
    });
  });

}
