import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_actions.dart';
import 'package:vtablasppl/logic/vtp_engine.dart';
import 'package:vtablasppl/logic/vtp_language.dart';
import 'package:vtablasppl/logic/vtp_statistics.dart';

void main() {
  group('Estadísticas agregadas VTP', () {
    test('resume conteos y métricas numéricas sin mezclar errores', () {
      const motor = VtpMotorEvaluacion();
      final lote = motor.evaluar(
        const VtpReferencia('A2'),
        [
          VtpContexto(casillas: {'A2': VtpValor.entero(4)}),
          VtpContexto(casillas: {'A2': VtpValor.decimal(2.5)}),
          VtpContexto(casillas: {'A2': VtpValor.logico(true)}),
          VtpContexto(casillas: const {}),
        ],
      );

      final stats = VtpEstadisticasLote.desde(lote);
      expect(stats.total, 4);
      expect(stats.errores, 1);
      expect(stats.resultadosNumericos, 2);
      expect(stats.suma, 6.5);
      expect(stats.minimo, 2.5);
      expect(stats.maximo, 4);
      expect(stats.promedio, 3.25);
    });

    test('estadísticas vacías no inventan mínimo, máximo ni promedio', () {
      final lote = VtpResultadoLote(const []);
      final stats = VtpEstadisticasLote.desde(lote);
      expect(stats.total, 0);
      expect(stats.resultadosNumericos, 0);
      expect(stats.suma, 0);
      expect(stats.minimo, isNull);
      expect(stats.maximo, isNull);
      expect(stats.promedio, isNull);
    });

    test('mantiene conteos de condiciones y errores', () {
      const motor = VtpMotorEvaluacion();
      final condicion = VtpBinaria(
        const VtpReferencia('A2'),
        VtpOperador.mayor,
        VtpConstante(VtpValor.entero(5)),
      );
      final lote = motor.evaluarCondiciones(condicion, [
        VtpContexto(casillas: {'A2': VtpValor.entero(8)}),
        VtpContexto(casillas: {'A2': VtpValor.entero(2)}),
        VtpContexto(casillas: const {}),
      ]);
      final stats = VtpEstadisticasLote.desde(lote);
      expect(stats.aceptadas, 1);
      expect(stats.rechazadas, 1);
      expect(stats.errores, 1);
    });
  });


  group('Estadísticas de acciones calculadas VTP', () {
    test('agrega cada clave por separado y excluye rechazos, errores y valores lógicos', () {
      final regla = VtpReglaResultado(
        condicion: VtpBinaria(
          const VtpReferencia('A1'),
          VtpOperador.mayor,
          VtpConstante(VtpValor.entero(0)),
        ),
        acciones: [
          VtpAccionCalcular(
            'doble',
            VtpBinaria(
              const VtpReferencia('A1'),
              VtpOperador.multiplicar,
              VtpConstante(VtpValor.entero(2)),
            ),
          ),
          VtpAccionCalcular(
            'es_par',
            VtpLlamada(VtpFuncion.esPar, const VtpReferencia('A1')),
          ),
        ],
      );
      final lote = regla.evaluar([
        VtpContexto(casillas: {'A1': VtpValor.entero(1)}),
        VtpContexto(casillas: {'A1': VtpValor.entero(3)}),
        VtpContexto(casillas: {'A1': VtpValor.entero(-1)}),
        VtpContexto(casillas: const {}),
      ]);

      final stats = VtpEstadisticasRegla.desde(lote);
      expect(stats.total, 4);
      expect(stats.aceptadas, 2);
      expect(stats.rechazadas, 1);
      expect(stats.errores, 1);
      expect(stats.calculos.keys, ['doble']);
      final doble = stats.calculos['doble']!;
      expect(doble.resultadosNumericos, 2);
      expect(doble.suma, 8);
      expect(doble.minimo, 2);
      expect(doble.maximo, 6);
      expect(doble.promedio, 4);
    });
  });

  group('Sumas explícitas de referencias VTP', () {
    test('suma referencias mapeadas en la aparición coincidente', () {
      final contexto = VtpContexto(
        casillas: {
          'D4': VtpValor.fijo('12'),
          'E4': VtpValor.entero(5),
        },
        referenciasRelativas: {'A2': 'D4'},
      );
      final suma = VtpOperacionesRejilla.sumarReferencias(
        contexto,
        ['A2.1', 'A2.2', 'E4'],
      );
      expect(suma.tipo, VtpTipoDato.entero);
      expect(suma.valor, 8);
    });

    test('suma decimales y conserva el tipo decimal', () {
      final contexto = VtpContexto(
        casillas: {
          'A1': VtpValor.decimal(1.25),
          'A2': VtpValor.entero(2),
        },
      );
      final suma = VtpOperacionesRejilla.sumarReferencias(
        contexto,
        ['A1', 'A2'],
      );
      expect(suma.tipo, VtpTipoDato.decimal);
      expect(suma.valor, 3.25);
    });

    test('rechaza lista vacía y referencias no numéricas', () {
      final contexto = VtpContexto(
        casillas: {'A1': VtpValor.logico(true)},
      );
      expect(
        () => VtpOperacionesRejilla.sumarReferencias(contexto, const []),
        throwsA(isA<VtpError>()),
      );
      expect(
        () => VtpOperacionesRejilla.sumarReferencias(contexto, ['A1']),
        throwsA(isA<VtpError>()),
      );
    });
  });
}
