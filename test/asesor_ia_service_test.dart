import 'package:flutter_test/flutter_test.dart';

import 'package:vtablasppl/ai/asesor_ia_service.dart';
import 'package:vtablasppl/logic/asesor.dart';
import 'package:vtablasppl/logic/backtest_asesor.dart';

void main() {
  group('AsesorIaService', () {
    test('serializa solo el ranking calculado y agrupa familias sin duplicar', () {
      const asesor = JugadaAsesorada(
        ranking: <FijoAsesorado>[
          FijoAsesorado(
            fijo: 7,
            puntaje: 4.25,
            razones: <String>[
              'Frecuencia #1',
              'Frecuencia #2',
              'Atraso #1',
            ],
          ),
        ],
        fuentes: 21,
        periodo: '2020–2026',
        totalSorteos: 1200,
        decena: 0,
        terminal: 7,
        cuadrante: 1,
        corte: 1,
      );

      final contexto = AsesorIaService.construirContexto(
        asesor: asesor,
        estado: 'FL',
        turno: 'M',
      );
      final ranking = contexto['ranking_top_10'] as List<dynamic>;
      final primero = ranking.single as Map<String, dynamic>;

      expect(contexto['estado'], 'FL');
      expect(contexto['turno'], 'M');
      expect(primero['fijo'], '07');
      expect(primero['puntaje'], 4.25);
      expect(primero['familias'], <String>['Atraso', 'Frecuencia']);
      expect(primero['razones'], hasLength(3));
      expect(contexto['fijos_del_corte'], hasLength(1));
      expect(
        (contexto['fijos_del_corte'] as List<dynamic>).single['fijo'],
        '07',
      );
      expect(contexto.containsKey('probabilidad'), isFalse);
      expect(contexto['advertencia'], contains('no son probabilidades'));
    });

    test('incluye backtest como medición descriptiva sin inventar valores', () {
      const asesor = JugadaAsesorada(
        ranking: <FijoAsesorado>[
          FijoAsesorado(fijo: 12, puntaje: 2, razones: <String>['Atraso #1']),
        ],
        fuentes: 1,
        periodo: '2025–2026',
        totalSorteos: 400,
        decena: 1,
        terminal: 2,
        cuadrante: 1,
      );
      const backtest = ResultadoAsesorWalkForward(
        series: <ResultadoSerieAsesor>[],
        metricas: <MedidaTopAsesor>[
          MedidaTopAsesor(k: 1, aciertos: 4, cortes: 400),
        ],
        omitidos: 5,
      );

      final contexto = AsesorIaService.construirContexto(
        asesor: asesor,
        estado: 'GA',
        turno: 'E',
        backtest: backtest,
      );
      final medicion =
          contexto['backtest_walk_forward'] as Map<String, dynamic>;
      final metrica =
          (medicion['metricas'] as List<dynamic>).single as Map<String, dynamic>;

      expect(medicion['cortes_evaluados'], 400);
      expect(medicion['cortes_omitidos'], 5);
      expect(metrica['top'], 1);
      expect(metrica['aciertos'], 4);
      expect(metrica['azar_porcentaje'], 1);
      expect(metrica.containsKey('probabilidad'), isFalse);
    });
  });
}
