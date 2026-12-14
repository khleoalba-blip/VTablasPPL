import 'dart:convert';

import '../logic/asesor.dart';
import '../logic/backtest_asesor.dart';
import 'nvidia_client.dart';

/// Capa explicativa: envía a NVIDIA únicamente resultados ya calculados.
/// No ejecuta ni modifica el motor matemático.
class AsesorIaService {
  AsesorIaService(this._client);

  final NvidiaClient _client;

  static const String _system = '''
Eres el explicador de VTablasPPL. Tu trabajo es interpretar resultados matemáticos
que ya calculó la aplicación. No eres un predictor ni un motor de sorteos.

REGLAS OBLIGATORIAS:
1. Usa exclusivamente los datos recibidos. No inventes ni completes números,
   rankings, porcentajes, probabilidades, conteos, fechas ni métricas.
2. No cambies el orden del ranking ni recomiendes números que no aparezcan en él.
3. Un puntaje, una razón o el consenso entre familias NO es una probabilidad
   de acierto ni una confianza calibrada.
4. Si hay señales contradictorias, explica la contradicción; no la ocultes.
5. Si faltan datos, dilo claramente. No deduzcas valores ausentes.
6. Si se incluye backtest, describe muestra, aciertos, referencia de azar e
   intervalos como resultados históricos descriptivos, no como garantía futura.
7. No prometas ventaja predictiva. Si el rendimiento no supera al azar de forma
   convincente, dilo con claridad.
8. Responde en español sencillo, separando: resumen, señales a favor,
   contradicciones y limitaciones. No agregues un pronóstico propio.
''';

  Future<String> explicar({
    required JugadaAsesorada asesor,
    required String estado,
    required String turno,
    ResultadoAsesorWalkForward? backtest,
  }) async {
    if (asesor.vacio) {
      throw const NvidiaApiException(
        'El asesor no tiene datos suficientes para explicar.',
      );
    }
    final contexto = construirContexto(
      asesor: asesor,
      estado: estado,
      turno: turno,
      backtest: backtest,
    );
    final model = await _client.config.leerModelo();
    return _client.completar(
      model: model,
      system: _system,
      user: 'Explica este resultado sin alterar sus datos:\n'
          '${jsonEncode(contexto)}',
      maxTokens: 900,
      temperature: 0.1,
    );
  }

  /// Serialización pública y determinista para poder probar el contrato sin red.
  static Map<String, dynamic> construirContexto({
    required JugadaAsesorada asesor,
    required String estado,
    required String turno,
    ResultadoAsesorWalkForward? backtest,
  }) {
    Map<String, dynamic> serializarFijo(FijoAsesorado f) {
      final familias = f.razones
          .map((razon) => razon.split(' #').first)
          .toSet()
          .toList()
        ..sort();
      return <String, dynamic>{
        'fijo': f.etiqueta,
        'puntaje': double.parse(f.puntaje.toStringAsFixed(4)),
        'familias': familias,
        'razones': f.razones,
      };
    }

    final top = asesor.ranking.take(10).map(serializarFijo).toList();
    final fijosDelCorte =
        asesor.recomendados.map(serializarFijo).toList();

    final datos = <String, dynamic>{
      'estado': estado,
      'turno': turno,
      'periodo': asesor.periodo,
      'sorteos_estudiados': asesor.totalSorteos,
      'familias_activas': asesor.fuentes,
      'familias_que_aportaron': asesor.detalleFuentes,
      'consenso_primer_fijo': asesor.consenso,
      'corte_fijos': asesor.corte,
      'cuadrante_ventana': asesor.cuadranteVentana,
      'cuadrante_z_descriptivo': asesor.cuadranteZ,
      'ultimo_fijo': asesor.ultimoFijo,
      'ultima_palabra': asesor.ultimoPalabra,
      'ranking_top_10': top,
      'fijos_del_corte': fijosDelCorte,
      'advertencia': 'Consenso y puntaje no son probabilidades de acierto.',
    };

    if (backtest != null) {
      datos['backtest_walk_forward'] = <String, dynamic>{
        'cortes_evaluados': backtest.cortes,
        'cortes_omitidos': backtest.omitidos,
        'metricas': backtest.metricas.map((m) => <String, dynamic>{
          'top': m.k,
          'aciertos': m.aciertos,
          'cortes': m.cortes,
          'tasa_porcentaje': double.parse(m.tasa.toStringAsFixed(4)),
          'azar_porcentaje': m.azar,
          'limite_wilson_95_inferior': double.parse(m.limiteInferior95.toStringAsFixed(4)),
          'limite_wilson_95_superior': double.parse(m.limiteSuperior95.toStringAsFixed(4)),
        }).toList(),
      };
    }
    return datos;
  }
}
