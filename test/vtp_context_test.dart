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
  });
}
