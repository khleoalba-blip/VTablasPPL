import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_language.dart';

void main() {
  const interprete = VtpInterprete();

  group('Referencias relativas VTP', () {
    test('traslada una casilla del patrón a su equivalente coincidente', () {
      final contexto = VtpContexto(
        casillas: {
          'D4': VtpValor.fijo('82'),
          'A2': VtpValor.fijo('19'),
        },
        referenciasRelativas: const {'A2': 'D4'},
      );

      expect(
        interprete.evaluar(const VtpReferencia('A2'), contexto).valor,
        '82',
      );
      expect(
        interprete.evaluar(const VtpReferencia('A2.1'), contexto).valor,
        '8',
      );
      expect(
        interprete.evaluar(const VtpReferencia('A2.2'), contexto).valor,
        '2',
      );
    });

    test('mantiene referencias no mapeadas en su coordenada original', () {
      final contexto = VtpContexto(
        casillas: {'A2': VtpValor.fijo('03'), 'B2': VtpValor.fijo('44')},
        referenciasRelativas: const {'A2': 'D4'},
      );

      expect(
        interprete.evaluar(const VtpReferencia('B2'), contexto).valor,
        '44',
      );
    });

    test('rechaza coordenadas inválidas en el mapa relativo', () {
      expect(
        () => VtpContexto(
          casillas: const {},
          referenciasRelativas: const {'A0': 'D4'},
        ),
        throwsA(isA<VtpError>()),
      );
      expect(
        () => VtpContexto(
          casillas: const {},
          referenciasRelativas: const {'A2': 'H4'},
        ),
        throwsA(isA<VtpError>()),
      );
    });

    test('no sustituye por error una referencia de dígito inválida', () {
      final contexto = VtpContexto(
        casillas: {'D4': VtpValor.fijo('82')},
        referenciasRelativas: const {'A2': 'D4'},
      );
      expect(
        () => interprete.evaluar(const VtpReferencia('A2.3'), contexto),
        throwsA(isA<VtpError>()),
      );
    });
  });
}
