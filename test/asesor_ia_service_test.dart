import 'package:flutter_test/flutter_test.dart';

import 'package:vtablasppl/ai/asesor_ia_service.dart';
import 'package:vtablasppl/ai/nvidia_client.dart';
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
              'Dobles en general · atraso 12',
              'Dobles en general #2',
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
      expect(primero['familias'], <String>['Atraso', 'Dobles en general', 'Frecuencia']);
      expect(primero['razones'], hasLength(5));
      expect(contexto['fijos_del_corte'], hasLength(1));
      expect(
        (contexto['fijos_del_corte'] as List<dynamic>).single['fijo'],
        '07',
      );
      expect(contexto.containsKey('probabilidad'), isFalse);
      expect(contexto['advertencia'], contains('no son probabilidades'));
    });

    test('serializa aportes de familias como datos estructurados', () {
      const asesor = JugadaAsesorada(
        ranking: <FijoAsesorado>[
          FijoAsesorado(
            fijo: 23,
            puntaje: 2.5,
            razones: <String>['Frecuencia #1'],
            aportes: <AporteAsesorado>[
              AporteAsesorado(
                familiaId: 'frecuencia',
                familia: 'Frecuencia',
                descripcion: 'Los más salidos del turno',
                peso: 1.5,
                puntuacion: 1.5,
                posicion: 1,
              ),
              AporteAsesorado(
                familiaId: 'atraso',
                familia: 'Atraso',
                descripcion: 'Mayor atraso medido',
                peso: 1,
                puntuacion: 1,
                posicion: 2,
              ),
            ],
          ),
        ],
        fuentes: 2,
        periodo: '2024–2026',
        totalSorteos: 800,
        decena: 2,
        terminal: 3,
        cuadrante: 1,
      );
      final contexto = AsesorIaService.construirContexto(
        asesor: asesor,
        estado: 'FL',
        turno: 'M',
      );
      final fijo = (contexto['ranking_top_10'] as List).single;
      expect(fijo['familias'], <String>['atraso', 'frecuencia']);
      expect(fijo['aportes'], hasLength(2));
      expect(fijo['aportes'][0]['familia_id'], 'frecuencia');
      expect(fijo['aportes'][0]['puntuacion'], 1.5);
      expect(fijo['aportes'][1]['descripcion'], 'Mayor atraso medido');
    });

    test('acepta etiquetas de estructura sin autorizar métricas nuevas', () {
      final respuesta = AsesorIaService.validarRespuestaNumerica(
        'El Top 10 es una lista de candidatos. El IC95 es descriptivo.',
        <String, dynamic>{'cortes': 40},
      );
      expect(respuesta, contains('Top 10'));
      expect(
        () => AsesorIaService.validarRespuestaNumerica(
          'El Top 10 alcanzó 95% de confianza.',
          <String, dynamic>{'cortes': 40},
        ),
        throwsA(isA<NvidiaApiException>()),
      );
    });

    test('acepta cifras respaldadas por el contexto', () {
      final respuesta = AsesorIaService.validarRespuestaNumerica(
        'El Top 1 obtuvo 4 aciertos en 400 cortes, con una tasa de 1%.',
        <String, dynamic>{
          'top': 1,
          'aciertos': 4,
          'cortes': 400,
          'tasa_porcentaje': 1.0,
        },
      );
      expect(respuesta, contains('4 aciertos'));
    });

    test('rechaza cifras que no existen en los datos originales', () {
      expect(
        () => AsesorIaService.validarRespuestaNumerica(
          'El resultado alcanzó un 99.5% de aciertos.',
          <String, dynamic>{
            'aciertos': 4,
            'cortes': 400,
            'tasa_porcentaje': 1.0,
          },
        ),
        throwsA(isA<NvidiaApiException>()),
      );
    });

    test('no permite que IC95 en metadatos autorice una cifra', () {
      expect(
        () => AsesorIaService.validarRespuestaNumerica(
          'El resultado tiene un 95% de confianza.',
          <String, dynamic>{
            'limite_wilson_95_inferior': 0.12,
            'limitacion': 'El IC95 es descriptivo, no confirmatorio.',
          },
        ),
        throwsA(isA<NvidiaApiException>()),
      );
    });

    test('serializa backtest independiente para interpretación NVIDIA', () {
      const backtest = ResultadoAsesorWalkForward(
        series: <ResultadoSerieAsesor>[
          ResultadoSerieAsesor(
            estado: 'FL',
            turno: 'M',
            desde: '01/01/26',
            hasta: '20/01/26',
            solicitados: 20,
            omitidos: 2,
            metricas: <MedidaTopAsesor>[
              MedidaTopAsesor(k: 1, aciertos: 1, cortes: 18),
            ],
          ),
        ],
        metricas: <MedidaTopAsesor>[
          MedidaTopAsesor(k: 1, aciertos: 1, cortes: 18),
        ],
        omitidos: 2,
      );

      final contexto = AsesorIaService.construirContextoBacktest(
        backtest: backtest,
        estado: 'FL',
        turno: 'M',
      );
      final global = (contexto['metricas_globales'] as List<dynamic>).single
          as Map<String, dynamic>;
      final serie = (contexto['series'] as List<dynamic>).single
          as Map<String, dynamic>;

      expect(contexto['tipo'], 'backtest_walk_forward_historico');
      expect(contexto['cortes_evaluados'], 18);
      expect(contexto['cortes_omitidos'], 2);
      expect(global['aciertos'], 1);
      expect(global['azar_porcentaje'], 1);
      expect(serie['desde'], '01/01/26');
      expect(serie['hasta'], '20/01/26');
      expect(serie['cortes_solicitados'], 20);
      expect(global.containsKey('probabilidad'), isFalse);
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
