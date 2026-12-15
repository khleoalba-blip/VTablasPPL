import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/logic/vtp_language.dart';
import 'package:vtablasppl/logic/vtp_patron_adapter.dart';

void main() {
  group('Adaptador de coincidencias a contexto VTP', () {
    final coincidencia = CoincidenciaPatron(
      estado: 'FL',
      turno: 'E',
      ordenAncla: 20261215,
      ordenHasta: 20261215,
      turnos: const ['E'],
      claves: const {'20261215|E'},
    );

    test('resuelve referencias del patrón sobre la rejilla coincidente', () {
      final contexto = VtpAdaptadorCoincidencia.crear(
        coincidencia: coincidencia,
        valoresCasillas: const {'D4': '82'},
        referenciasRelativas: const {'A2': 'D4'},
        posicion: 3,
      );

      expect(contexto.resolver('A2').valor, '82');
      expect(contexto.resolver('A2.1').valor, '8');
      expect(contexto.resolver('A2.2').valor, '2');
      expect(contexto.fecha!.valor, DateTime(2026, 12, 15));
      expect(contexto.turno!.valor, 'E');
      expect(contexto.posicion!.valor, 3);
    });

    test('no reutiliza la coordenada original cuando la coincidencia está corrida', () {
      final contexto = VtpAdaptadorCoincidencia.crear(
        coincidencia: coincidencia,
        valoresCasillas: const {'D4': '82', 'A2': '19'},
        referenciasRelativas: const {'A2': 'D4'},
        posicion: 1,
      );

      expect(contexto.resolver('A2').valor, '82');
      expect(contexto.resolver('D4').valor, '82');
    });

    test('rechaza referencias relativas sin valor en la rejilla coincidente', () {
      expect(
        () => VtpAdaptadorCoincidencia.crear(
          coincidencia: coincidencia,
          valoresCasillas: const {'C3': '44'},
          referenciasRelativas: const {'A2': 'D4'},
          posicion: 1,
        ),
        throwsA(isA<VtpError>()),
      );
    });

    test('rechaza coordenadas inválidas', () {
      expect(
        () => VtpAdaptadorCoincidencia.crear(
          coincidencia: coincidencia,
          valoresCasillas: const {'H4': '82'},
          referenciasRelativas: const {'A2': 'H4'},
          posicion: 1,
        ),
        throwsA(isA<VtpError>()),
      );
    });
  });
}
