import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_language.dart';

void main() {
  const interprete = VtpInterprete();

  group('Contexto por aparición VTP', () {
    test('cada coincidencia resuelve sus propias casillas', () {
      final primera = VtpContexto(
        casillas: {'A2': VtpValor.fijo('03')},
        fecha: DateTime(2026, 12, 13),
        turno: 'Mañana',
        posicion: 1,
      );
      final segunda = VtpContexto(
        casillas: {'A2': VtpValor.fijo('87')},
        fecha: DateTime(2026, 12, 14),
        turno: 'Tarde',
        posicion: 2,
      );

      const referencia = VtpReferencia('A2.1');
      expect(interprete.evaluar(referencia, primera).valor, '0');
      expect(interprete.evaluar(referencia, segunda).valor, '8');
    });

    test('expone fecha, turno y posición de la coincidencia actual', () {
      final contexto = VtpContexto(
        casillas: const {},
        fecha: DateTime(2026, 12, 14),
        turno: 'Tarde',
        posicion: 3,
      );

      expect(
        interprete.evaluar(
          const VtpReferenciaCampo(VtpCampoContexto.fecha), contexto,
        ).valor,
        DateTime(2026, 12, 14),
      );
      expect(
        interprete.evaluar(
          const VtpReferenciaCampo(VtpCampoContexto.turno), contexto,
        ).valor,
        'Tarde',
      );
      expect(
        interprete.evaluar(
          const VtpReferenciaCampo(VtpCampoContexto.posicion), contexto,
        ).valor,
        3,
      );
    });

    test('falla de forma explícita si falta un metadato', () {
      final contexto = VtpContexto(casillas: const {});
      expect(
        () => interprete.evaluar(
          const VtpReferenciaCampo(VtpCampoContexto.turno), contexto,
        ),
        throwsA(isA<VtpError>()),
      );
    });

    test('valida turno y posición', () {
      expect(() => VtpValor.turno('  '), throwsA(isA<VtpError>()));
      expect(() => VtpValor.posicion(0), throwsA(isA<VtpError>()));
    });

    test('mapea la casilla del patrón a su equivalente en cada coincidencia', () {
      final contexto = VtpContexto(
        casillas: {
          'D4': VtpValor.fijo('82'),
          'E4': VtpValor.fijo('19'),
        },
        referenciasRelativas: {'A2': 'D4', 'B2': 'E4'},
      );

      expect(
        interprete.evaluar(const VtpReferencia('A2'), contexto).valor,
        '82',
      );
      expect(
        interprete.evaluar(const VtpReferencia('B2'), contexto).valor,
        '19',
      );
    });

    test('mapea referencias de dígitos conservando el sufijo .1 y .2', () {
      final contexto = VtpContexto(
        casillas: {'D4': VtpValor.fijo('08')},
        referenciasRelativas: {'A2': 'D4'},
      );

      expect(
        interprete.evaluar(const VtpReferencia('A2.1'), contexto).valor,
        '0',
      );
      expect(
        interprete.evaluar(const VtpReferencia('A2.2'), contexto).valor,
        '8',
      );
    });

    test('sin mapeo usa la coordenada original de la coincidencia', () {
      final contexto = VtpContexto(
        casillas: {'A2': VtpValor.fijo('37')},
      );

      expect(
        interprete.evaluar(const VtpReferencia('A2.2'), contexto).valor,
        '7',
      );
    });

    test('rechaza coordenadas inválidas en el mapa relativo', () {
      expect(
        () => VtpContexto(
          casillas: const {},
          referenciasRelativas: {'A0': 'D4'},
        ),
        throwsA(isA<VtpError>()),
      );
      expect(
        () => VtpContexto(
          casillas: const {},
          referenciasRelativas: {'A2': 'H4'},
        ),
        throwsA(isA<VtpError>()),
      );
    });

    test('un mapeo no inventa valores si la casilla equivalente no existe', () {
      final contexto = VtpContexto(
        casillas: const {},
        referenciasRelativas: {'A2': 'D4'},
      );

      expect(
        () => interprete.evaluar(const VtpReferencia('A2'), contexto),
        throwsA(isA<VtpError>()),
      );
    });
  });
}
