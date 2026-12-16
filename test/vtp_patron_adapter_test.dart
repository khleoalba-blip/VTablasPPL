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

    test('deriva referencias usando el día y la rejilla de cada coincidencia', () {
      final patron = PatronTabla.construir(
        estado: 'FL',
        elegidas: const [
          CeldaOrigen(orden: 20261215, turno: 'E', fijo: '82'),
          CeldaOrigen(orden: 20261217, turno: 'E', fijo: '31'),
        ],
      )!;
      final aparicion = CoincidenciaPatron(
        estado: 'FL',
        turno: 'E',
        ordenAncla: 20261217,
        ordenHasta: 20261219,
        turnos: const ['E'],
        claves: const {'20261217|E', '20261219|E'},
      );
      final contexto = VtpAdaptadorCoincidencia.desdePatron(
        patron: patron,
        coincidencia: aparicion,
        indices: const {
          'FL': {
            20261217: {'E': '82'},
            20261219: {'E': '31'},
          },
        },
        posicion: 2,
      );

      // El dibujo original cae martes/jueves (C1/E1); esta aparición,
      // jueves/sábado (E1/G1). Las referencias siguen al dibujo.
      expect(contexto.resolver('C1').valor, '82');
      expect(contexto.resolver('E1').valor, '31');
      expect(contexto.referenciasRelativas, {'C1': 'E1', 'E1': 'G1'});
      expect(contexto.posicion!.valor, 2);
    });

    test('mapea turnos como filas independientes de la rejilla', () {
      final patron = PatronTabla.construir(
        estado: 'GA',
        elegidas: const [
          CeldaOrigen(orden: 20261214, turno: 'M', fijo: '12'),
          CeldaOrigen(orden: 20261214, turno: 'E', fijo: '34'),
        ],
      )!;
      final aparicion = CoincidenciaPatron(
        estado: 'GA',
        turno: 'M',
        ordenAncla: 20261221,
        ordenHasta: 20261221,
        turnos: const ['M', 'E'],
        claves: const {'20261221|M', '20261221|E'},
      );
      final contexto = VtpAdaptadorCoincidencia.desdePatron(
        patron: patron,
        coincidencia: aparicion,
        indices: const {
          'GA': {
            20261221: {'M': '56', 'E': '78'},
          },
        },
        posicion: 1,
      );

      expect(contexto.resolver('B1').valor, '56');
      expect(contexto.resolver('B2').valor, '78');
      expect(contexto.referenciasRelativas, {'B1': 'B1', 'B2': 'B2'});
    });

    test('rechaza una casilla que no pertenece a la coincidencia', () {
      final patron = PatronTabla.construir(
        estado: 'FL',
        elegidas: const [
          CeldaOrigen(orden: 20261215, turno: 'E', fijo: '82'),
          CeldaOrigen(orden: 20261217, turno: 'E', fijo: '31'),
        ],
      )!;
      final aparicion = CoincidenciaPatron(
        estado: 'FL',
        turno: 'E',
        ordenAncla: 20261217,
        ordenHasta: 20261219,
        turnos: const ['E'],
        claves: const {'20261217|E'},
      );
      expect(
        () => VtpAdaptadorCoincidencia.desdePatron(
          patron: patron,
          coincidencia: aparicion,
          indices: const {
            'FL': {
              20261217: {'E': '82'},
              20261219: {'E': '31'},
            },
          },
          posicion: 1,
        ),
        throwsA(isA<VtpError>()),
      );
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

    test('adapta Cubabingo usando día del mes y columnas mes/turno', () {
      final patron = PatronTabla.construir(
        estado: 'FL',
        elegidas: const [
          CeldaOrigen(orden: 20260105, turno: 'M', fijo: '82'),
          CeldaOrigen(orden: 20260106, turno: 'E', fijo: '31'),
        ],
      )!;
      final aparicion = CoincidenciaPatron(
        estado: 'FL',
        turno: 'M',
        ordenAncla: 20260210,
        ordenHasta: 20260211,
        turnos: const [],
        claves: const {'20260210|M', '20260211|E'},
      );
      final contexto = VtpAdaptadorCoincidencia.desdePatronCubabingo(
        patron: patron,
        coincidencia: aparicion,
        indices: const {
          'FL': {
            20260210: {'M': '64'},
            20260211: {'E': '27'},
          },
        },
        posicion: 4,
      );
      expect(contexto.resolver('A5').valor, '64');
      expect(contexto.resolver('B6').valor, '27');
      expect(contexto.referenciasRelativas, {'A5': 'A10', 'B6': 'B11'});
      expect(contexto.posicion!.valor, 4);
    });


    test('mantiene el año al trasladar Cubabingo de diciembre a enero', () {
      final patron = PatronTabla.construir(
        estado: 'FL',
        elegidas: const [
          CeldaOrigen(orden: 20261205, turno: 'M', fijo: '82'),
          CeldaOrigen(orden: 20270106, turno: 'E', fijo: '31'),
        ],
      )!;
      final aparicion = CoincidenciaPatron(
        estado: 'FL',
        turno: 'M',
        ordenAncla: 20261110,
        ordenHasta: 20261211,
        turnos: const [],
        claves: const {'20261110|M', '20261211|E'},
      );
      final contexto = VtpAdaptadorCoincidencia.desdePatronCubabingo(
        patron: patron,
        coincidencia: aparicion,
        indices: const {
          'FL': {
            20261110: {'M': '64'},
            20261211: {'E': '27'},
          },
        },
        posicion: 1,
      );

      expect(contexto.resolver('A5').valor, '64');
      expect(contexto.resolver('D6').valor, '27');
      expect(contexto.referenciasRelativas, {'A5': 'A10', 'D6': 'D11'});
    });

    test('mantiene el año destino al cruzar de diciembre a enero en Cubabingo', () {
      final patron = PatronTabla.construir(
        estado: 'FL',
        elegidas: const [
          CeldaOrigen(orden: 20261130, turno: 'M', fijo: '82'),
          CeldaOrigen(orden: 20261231, turno: 'E', fijo: '31'),
        ],
      )!;
      final aparicion = CoincidenciaPatron(
        estado: 'FL',
        turno: 'M',
        ordenAncla: 20261230,
        ordenHasta: 20270131,
        turnos: const [],
        claves: const {'20261230|M', '20270131|E'},
      );
      final contexto = VtpAdaptadorCoincidencia.desdePatronCubabingo(
        patron: patron,
        coincidencia: aparicion,
        indices: const {
          'FL': {
            20261230: {'M': '64'},
            20270131: {'E': '27'},
          },
        },
        posicion: 1,
      );

      expect(contexto.resolver('A30').valor, '64');
      expect(contexto.resolver('D31').valor, '27');
      expect(contexto.referenciasRelativas, {'A30': 'A30', 'D31': 'D31'});
    });

    test('rechaza coordenadas Cubabingo que exceden siete columnas', () {
      final patron = PatronTabla.construir(
        estado: 'FL',
        elegidas: const [
          CeldaOrigen(orden: 20260105, turno: 'M', fijo: '82'),
          CeldaOrigen(orden: 20260405, turno: 'E', fijo: '31'),
        ],
      )!;
      final aparicion = CoincidenciaPatron(
        estado: 'FL',
        turno: 'M',
        ordenAncla: 20260210,
        ordenHasta: 20260510,
        turnos: const [],
        claves: const {},
      );
      expect(
        () => VtpAdaptadorCoincidencia.desdePatronCubabingo(
          patron: patron,
          coincidencia: aparicion,
          indices: const {'FL': {}},
          posicion: 1,
        ),
        throwsA(isA<VtpError>()),
      );
    });

  });
}
