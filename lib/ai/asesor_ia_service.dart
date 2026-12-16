import 'dart:convert';

import '../logic/asesor.dart';
import '../logic/backtest_asesor.dart';
import 'nvidia_client.dart';

/// Capa explicativa: envía a NVIDIA únicamente resultados ya calculados.
/// No ejecuta ni modifica el motor matemático.
class AsesorIaService {
  AsesorIaService(this._client);

  final AsesorCompletionClient _client;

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
    final respuesta = await _client.completar(
      model: model,
      system: _system,
      user: 'Explica este resultado sin alterar sus datos. '
          'No escribas cifras que no aparezcan en el contexto:\n'
          '${jsonEncode(contexto)}',
      maxTokens: 900,
      temperature: 0.1,
    );
    return validarRespuestaNumerica(respuesta, contexto);
  }

  /// Explica únicamente las métricas ya calculadas del backtest.
  /// No necesita un ranking actual ni puede modificar el resultado histórico.
  Future<String> explicarBacktest({
    required ResultadoAsesorWalkForward backtest,
    required String estado,
    required String turno,
  }) async {
    if (backtest.cortes == 0) {
      throw const NvidiaApiException(
        'No hay cortes válidos suficientes para interpretar esta evaluación.',
      );
    }
    final contexto = construirContextoBacktest(
      backtest: backtest,
      estado: estado,
      turno: turno,
    );
    final model = await _client.config.leerModelo();
    final respuesta = await _client.completar(
      model: model,
      system: _system,
      user: 'Interpreta exclusivamente estas métricas históricas. '
          'No calcules ni agregues otras cifras. No escribas cifras que no '
          'aparezcan en el contexto:\n${jsonEncode(contexto)}',
      maxTokens: 700,
      temperature: 0.1,
    );
    return validarRespuestaNumerica(respuesta, contexto);
  }

  /// Rechaza cifras no respaldadas por el contexto enviado al modelo.
  /// La validación es conservadora: ante una cifra nueva, descarta la
  /// explicación completa en vez de mostrar una afirmación no verificada.
  static String validarRespuestaNumerica(
    String respuesta,
    Map<String, dynamic> contexto,
  ) {
    // Se excluyen únicamente etiquetas fijas de presentación, no métricas.
    // "95%" permanece intacto y se rechaza si no está respaldado.
    final textoValidable = respuesta
        .replaceAll('Top 10', 'Top')
        .replaceAll('Top 1', 'Top')
        .replaceAll('Top 3', 'Top')
        .replaceAll('Top 5', 'Top')
        .replaceAll('top 10', 'top')
        .replaceAll('top 1', 'top')
        .replaceAll('top 3', 'top')
        .replaceAll('top 5', 'top')
        .replaceAll('IC95', 'intervalo')
        .replaceAll('ic95', 'intervalo');
    final patron = RegExp(r'[0-9]+(?:[.,][0-9]+)?');
    final permitidos = _numerosRespaldados(contexto);
    final encontrados = patron
        .allMatches(textoValidable)
        .map((m) => m.group(0)!)
        .toSet();
    final noRespaldados = encontrados
        .where((n) => !permitidos.contains(_normalizarNumero(n)))
        .toList()
      ..sort();
    if (noRespaldados.isNotEmpty) {
      throw NvidiaApiException(
        'La IA introdujo cifras que no están en los datos originales '
        '(${noRespaldados.join(', ')}). Se descartó la explicación para '
        'evitar mostrar información no verificada. Inténtalo de nuevo.',
      );
    }
    return respuesta.trim();
  }

  /// Recoge cifras de valores, nunca de nombres de campos JSON.
  /// Omite textos de advertencia/limitación para que etiquetas como IC95
  /// no autoricen por accidente una afirmación numérica del modelo.
  static Set<String> _numerosRespaldados(
    Object? valor, {
    String? clave,
  }) {
    const clavesNoNumericas = <String>{'tipo', 'advertencia', 'limitacion'};
    if (clave != null && clavesNoNumericas.contains(clave)) {
      return <String>{};
    }
    final numeros = <String>{};
    final patron = RegExp(r'[0-9]+(?:[.,][0-9]+)?');
    if (valor is num) {
      numeros.add(_normalizarNumero(valor.toString()));
    } else if (valor is String) {
      numeros.addAll(
        patron
            .allMatches(valor)
            .map((m) => _normalizarNumero(m.group(0)!)),
      );
    } else if (valor is Map) {
      for (final entrada in valor.entries) {
        numeros.addAll(
          _numerosRespaldados(
            entrada.value,
            clave: entrada.key.toString(),
          ),
        );
      }
    } else if (valor is Iterable) {
      for (final elemento in valor) {
        numeros.addAll(_numerosRespaldados(elemento));
      }
    }
    return numeros;
  }

  static String _normalizarNumero(String valor) {
    final partes = valor.replaceAll(',', '.').split('.');
    if (partes.length == 1) return partes.first;
    final decimal = partes[1].replaceFirst(RegExp(r'0+$'), '');
    return decimal.isEmpty ? partes.first : '${partes.first}.$decimal';
  }

  /// Contrato serializable y comprobable sin conexión de red.
  static Map<String, dynamic> construirContextoBacktest({
    required ResultadoAsesorWalkForward backtest,
    required String estado,
    required String turno,
  }) {
    Map<String, dynamic> serializarMedida(MedidaTopAsesor medida) =>
        <String, dynamic>{
          'top': medida.k,
          'aciertos': medida.aciertos,
          'cortes': medida.cortes,
          'tasa_porcentaje': double.parse(medida.tasa.toStringAsFixed(4)),
          'azar_porcentaje': medida.azar,
          'limite_wilson_95_inferior':
              double.parse(medida.limiteInferior95.toStringAsFixed(4)),
          'limite_wilson_95_superior':
              double.parse(medida.limiteSuperior95.toStringAsFixed(4)),
          'z_descriptivo': double.parse(medida.zVsAzar.toStringAsFixed(4)),
        };

    return <String, dynamic>{
      'tipo': 'backtest_walk_forward_historico',
      'estado': estado,
      'turno': turno,
      'cortes_evaluados': backtest.cortes,
      'cortes_omitidos': backtest.omitidos,
      'metricas_globales': backtest.metricas.map(serializarMedida).toList(),
      'series': backtest.series.map((serie) => <String, dynamic>{
        'estado': serie.estado,
        'turno': serie.turno,
        'desde': serie.desde,
        'hasta': serie.hasta,
        'cortes_solicitados': serie.solicitados,
        'cortes_evaluados': serie.cortes,
        'cortes_omitidos': serie.omitidos,
        'metricas': serie.metricas.map(serializarMedida).toList(),
      }).toList(),
      'limitacion': 'Los cortes temporales pueden estar relacionados; '
          'el IC95 y z son descriptivos, no pruebas confirmatorias.',
    };
  }

  /// Serialización pública y determinista para poder probar el contrato sin red.
  static Map<String, dynamic> construirContexto({
    required JugadaAsesorada asesor,
    required String estado,
    required String turno,
    ResultadoAsesorWalkForward? backtest,
  }) {
    Map<String, dynamic> serializarFijo(FijoAsesorado f) {
      final familias = f.familias;
      return <String, dynamic>{
        'fijo': f.etiqueta,
        'puntaje': double.parse(f.puntaje.toStringAsFixed(4)),
        'familias': familias,
        'aportes': f.aportes.map((aporte) => <String, dynamic>{
          'familia_id': aporte.familiaId,
          'familia': aporte.familia,
          'descripcion': aporte.descripcion,
          'peso': double.parse(aporte.peso.toStringAsFixed(4)),
          'puntuacion': double.parse(aporte.puntuacion.toStringAsFixed(4)),
          if (aporte.posicion != null) 'posicion': aporte.posicion,
        }).toList(),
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
      'catalogo_familias_activas': FuenteAsesor.todas
          .where((fuente) => asesor.detalleFuentes.any((detalle) =>
              detalle == fuente.nombre ||
              detalle.startsWith('${fuente.nombre} ·')))
          .map((fuente) => <String, dynamic>{
                'familia_id': fuente.nombre,
                'nombre': fuente.nombre,
                'descripcion': fuente.detalle,
                'peso_base': fuente.peso,
              })
          .toList(),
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
