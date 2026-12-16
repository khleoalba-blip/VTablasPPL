import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/logic/vtp_language.dart';
import 'package:vtablasppl/logic/vtp_patron_adapter.dart';
import 'package:vtablasppl/logic/vtp_service.dart';
import 'package:vtablasppl/logic/vtp_blocks.dart';

void main() {
  final coincidencia = CoincidenciaPatron(
    estado: 'FL',
    turno: 'E',
    ordenAncla: 20261215,
    ordenHasta: 20261215,
    turnos: const ['E'],
    claves: const {'20261215|E'},
  );

  VtpContexto contexto(String fijo, {int posicion = 1}) =>
      VtpAdaptadorCoincidencia.crear(
        coincidencia: coincidencia,
        valoresCasillas: {'D4': fijo},
        referenciasRelativas: const {'A2': 'D4'},
        posicion: posicion,
      );

  group('Ejecución visual VTP sobre coincidencias', () {
    test('compila, evalúa condición, marca y calcula por aparición', () {
      final ejecucion = const VtpServicioEjecucionVisual().ejecutar(
        condicion: VtpBloqueBinario(
          'cond',
          operador: VtpOperador.mayorIgual,
          izquierda: const VtpBloqueReferencia('decena', 'A2.1'),
          derecha: VtpBloqueConstante('cinco', VtpValor.entero(5)),
        ),
        acciones: [
          const VtpBloqueAccionMarcar('marca', 'A2'),
          VtpBloqueAccionCalcular(
            'calculo',
            'suma',
            VtpBloqueFuncion(
              'funcion-suma',
              VtpFuncion.sumaCifras,
              const VtpBloqueReferencia('ref-calculo', 'A2'),
            ),
          ),
        ],
        apariciones: [contexto('82', posicion: 1), contexto('31', posicion: 2)],
      );

      expect(ejecucion.resultados.total, 2);
      expect(ejecucion.resultados.aceptadas, 1);
      expect(ejecucion.resultados.rechazadas, 1);
      expect(ejecucion.resultados.errores, 0);
      final aceptada = ejecucion.resultados.resultados.first;
      expect(aceptada.marcas.single.referencia, 'A2');
      expect(aceptada.marcas.single.valor.valor, '82');
      expect(aceptada.calculos.single.clave, 'suma');
      expect(aceptada.calculos.single.valor.valor, 10);
      expect(ejecucion.resultados.resultados.last.marcas, isEmpty);
    });

    test('ejecuta con contextos derivados de cada coincidencia real', () {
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

      final ejecucion = const VtpServicioEjecucionVisual().ejecutarPatron(
        condicion: VtpBloqueConstante('regla-real', VtpValor.logico(true)),
        acciones: const [
          VtpBloqueAccionMarcar('marca-real', 'C1'),
          VtpBloqueAccionCalcular(
            'calculo-real',
            'suma',
            VtpBloqueFuncion(
              'funcion-real',
              VtpFuncion.sumaCifras,
              VtpBloqueReferencia('referencia-real', 'C1'),
            ),
          ),
        ],
        patron: patron,
        coincidencias: [aparicion],
        indices: const {
          'FL': {
            20261217: {'E': '82'},
            20261219: {'E': '31'},
          },
        },
      );

      expect(ejecucion.resultados.aceptadas, 1);
      expect(ejecucion.resultados.resultados.single.marcas.single.valor.valor, '82');
      expect(ejecucion.resultados.resultados.single.calculos.single.valor.valor, 10);
    });

    test('ejecuta fórmulas sobre coincidencias reales de Cubabingo', () {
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
      final ejecucion =
          const VtpServicioEjecucionVisual().ejecutarPatronCubabingo(
        condicion: VtpBloqueConstante('regla-cuba', VtpValor.logico(true)),
        acciones: const [
          VtpBloqueAccionMarcar('marca-cuba', 'A10'),
          VtpBloqueAccionCalcular(
            'calculo-cuba',
            'suma',
            VtpBloqueFuncion(
              'funcion-cuba',
              VtpFuncion.sumaCifras,
              VtpBloqueReferencia('referencia-cuba', 'A10'),
            ),
          ),
        ],
        patron: patron,
        coincidencias: [aparicion],
        indices: const {
          'FL': {
            20260210: {'M': '64'},
            20260211: {'E': '27'},
          },
        },
      );
      expect(ejecucion.resultados.total, 1);
      expect(ejecucion.resultados.aceptadas, 1);
      expect(ejecucion.resultados.resultados.single.marcas.single.valor.valor, '64');
      expect(ejecucion.resultados.resultados.single.calculos.single.valor.valor, 10);
    });

    test('ejecuta SI/SI NO dentro de una acción Calcular', () {
      final ejecucion = const VtpServicioEjecucionVisual().ejecutar(
        condicion: VtpBloqueConstante('regla', VtpValor.logico(true)),
        acciones: [
          VtpBloqueAccionCalcular(
            'calculo',
            'evaluacion',
            VtpBloqueCondicional(
              'si',
              condicion: VtpBloqueBinario(
                'comparacion',
                operador: VtpOperador.mayor,
                izquierda: const VtpBloqueReferencia('ref', 'A2.1'),
                derecha: VtpBloqueConstante('limite', VtpValor.entero(5)),
              ),
              siVerdadero: VtpBloqueConstante('verdadero', VtpValor.entero(100)),
              siFalso: VtpBloqueConstante('falso', VtpValor.entero(0)),
            ),
          ),
        ],
        apariciones: [contexto('82'), contexto('31', posicion: 2)],
      );

      expect(ejecucion.resultados.aceptadas, 2);
      expect(
        ejecucion.resultados.resultados.map((r) => r.calculos.single.valor.valor),
        [100, 0],
      );
    });

    test('mantiene errores aislados y no publica cálculos parciales', () {
      final ejecucion = const VtpServicioEjecucionVisual().ejecutar(
        condicion: VtpBloqueConstante('regla', VtpValor.logico(true)),
        acciones: [
          VtpBloqueAccionCalcular(
            'calculo',
            'primero',
            VtpBloqueConstante('valor', VtpValor.entero(7)),
          ),
          const VtpBloqueAccionMarcar('marca', 'Z99'),
        ],
        apariciones: [contexto('82')],
      );

      expect(ejecucion.resultados.errores, 1);
      expect(ejecucion.resultados.resultados.single.calculos, isEmpty);
      expect(ejecucion.resultados.resultados.single.marcas, isEmpty);
    });
  });

    test('compara conjuntamente estados y turnos de FL, GA y NY', () {
      final patron = PatronTabla.construir(
        estado: 'FL',
        elegidas: const [
          CeldaOrigen(orden: 20261215, turno: 'M', fijo: '82'),
          CeldaOrigen(orden: 20261217, turno: 'M', fijo: '31'),
        ],
      )!;
      CoincidenciaPatron coincidencia(String estado, String turno) =>
          CoincidenciaPatron(
            estado: estado,
            turno: turno,
            ordenAncla: 20261217,
            ordenHasta: 20261219,
            turnos: [turno],
            claves: {'20261217|$turno', '20261219|$turno'},
          );

      final ejecucion = const VtpServicioEjecucionVisual().ejecutarPatron(
        condicion: VtpBloqueConstante('regla-global', VtpValor.logico(true)),
        patron: patron,
        coincidencias: [
          coincidencia('FL', 'M'),
          coincidencia('FL', 'E'),
          coincidencia('GA', 'N'),
          coincidencia('NY', 'E'),
        ],
        indices: const {
          'FL': {
            20261217: {'M': '82', 'E': '64'},
            20261219: {'M': '31', 'E': '27'},
          },
          'GA': {
            20261217: {'N': '56'},
            20261219: {'N': '78'},
          },
          'NY': {
            20261217: {'E': '45'},
            20261219: {'E': '18'},
          },
        },
      );

      expect(ejecucion.resultados.aceptadas, 4);
      expect(ejecucion.estadisticas.porSerie.keys, containsAll([
        'FL|M', 'FL|E', 'GA|N', 'NY|E',
      ]));
      expect(ejecucion.estadisticas.porSerie['FL|M']!.aceptadas, 1);
      expect(ejecucion.estadisticas.porSerie['FL|E']!.total, 1);
      expect(ejecucion.estadisticas.porSerie['GA|N']!.total, 1);
      expect(ejecucion.estadisticas.porSerie['NY|E']!.tasaAceptacion, 100);
    });

}
