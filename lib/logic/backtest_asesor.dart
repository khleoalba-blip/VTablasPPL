/// Backtest temporal del asesor completo.
///
/// Cada predicción recibe la base global disponible antes de la fecha del
/// sorteo evaluado. Así el motor conserva el contexto de otras loterías, pero
/// ningún sorteo del mismo día ni posterior puede filtrarse al cálculo.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Color;

import '../models/sorteo.dart';
import 'asesor.dart';

class SerieAsesorBacktest {
  const SerieAsesorBacktest({
    required this.estado,
    required this.turno,
    this.cortes = 40,
  });

  final String estado;
  final String turno;
  final int cortes;
}

class MedidaTopAsesor {
  const MedidaTopAsesor({
    required this.k,
    required this.aciertos,
    required this.cortes,
  });

  final int k;
  final int aciertos;
  final int cortes;

  double get tasa => cortes == 0 ? 0 : aciertos / cortes * 100;
  double get azar => k.toDouble();
  double get excesoSobreAzar => tasa - azar;

  /// Estadístico descriptivo; los cortes temporales no son necesariamente
  /// independientes y no debe interpretarse como prueba confirmatoria.
  double get zVsAzar {
    if (cortes == 0) return 0;
    final p = k / 100;
    final error = math.sqrt(p * (1 - p) / cortes);
    return error == 0 ? 0 : (aciertos / cortes - p) / error;
  }

  double get limiteInferior95 => _wilson(false);
  double get limiteSuperior95 => _wilson(true);

  double _wilson(bool superior) {
    if (cortes == 0) return 0;
    const z = 1.96;
    final n = cortes.toDouble();
    final p = aciertos / n;
    final z2 = z * z;
    final divisor = 1 + z2 / n;
    final centro = (p + z2 / (2 * n)) / divisor;
    final margen =
        z * math.sqrt(p * (1 - p) / n + z2 / (4 * n * n)) / divisor;
    return (superior ? centro + margen : centro - margen) * 100;
  }
}

class ResultadoSerieAsesor {
  const ResultadoSerieAsesor({
    required this.estado,
    required this.turno,
    required this.desde,
    required this.hasta,
    required this.solicitados,
    required this.omitidos,
    required this.metricas,
  });

  final String estado;
  final String turno;
  final String desde;
  final String hasta;
  final int solicitados;
  final int omitidos;
  final List<MedidaTopAsesor> metricas;

  int get cortes => metricas.isEmpty ? 0 : metricas.first.cortes;
}

class ResultadoAsesorWalkForward {
  const ResultadoAsesorWalkForward({
    required this.series,
    required this.metricas,
    required this.omitidos,
  });

  final List<ResultadoSerieAsesor> series;
  final List<MedidaTopAsesor> metricas;
  final int omitidos;

  int get cortes => metricas.isEmpty ? 0 : metricas.first.cortes;
}

/// Evalúa el ranking de [asesorar] con cortes estrictamente cronológicos.
///
/// Para cada objetivo se entrega a [asesorar] toda la base con fecha anterior
/// al objetivo. Se excluye el día completo para evitar que otros sorteos de esa
/// misma fecha filtren información que no estaría disponible al predecir.
ResultadoAsesorWalkForward medirAsesorWalkForward({
  required List<Sorteo> datos,
  required List<SerieAsesorBacktest> series,
  bool secuencia1 = false,
  Color? Function(String fijo)? colorDe,
  Map<String, List<String>>? charada,
}) {
  const ks = <int>[1, 3, 5, 10];
  final base = datos.toList()..sort((a, b) => a.orden.compareTo(b.orden));
  final resultados = <ResultadoSerieAsesor>[];
  final aciertosTotales = <int, int>{for (final k in ks) k: 0};
  var cortesTotales = 0;
  var omitidosTotales = 0;
  final seriesProcesadas = <String>{};

  for (final muestra in series) {
    if (muestra.cortes <= 0) continue;
    // Evita ponderar dos veces una misma lotería/turno si la configuración
    // de la evaluación contiene accidentalmente una serie duplicada.
    if (!seriesProcesadas.add('${muestra.estado}_${muestra.turno}')) continue;
    final registros = base
        .where((s) => s.state == muestra.estado && s.draw == muestra.turno)
        .toList()
      ..sort((a, b) => a.orden.compareTo(b.orden));

    // El objetivo debe tener al menos 300 resultados previos de su propia serie.
    if (registros.length <= 300) {
      omitidosTotales += muestra.cortes;
      continue;
    }
    final inicio = math.max(300, registros.length - muestra.cortes).toInt();
    final aciertos = <int, int>{for (final k in ks) k: 0};
    var evaluados = 0;
    var omitidos = 0;
    String? fechaDesde;
    String? fechaHasta;

    for (var i = inicio; i < registros.length; i++) {
      final objetivo = registros[i];
      final finGlobal = _limiteAntesDe(base, objetivo.orden);
      final finSerie = _limiteAntesDe(registros, objetivo.orden);
      final historial = base.take(finGlobal).toList(growable: false);
      final asesor = asesorar(
        datos: historial,
        estado: muestra.estado,
        turno: muestra.turno,
        secuencia1: secuencia1,
        colorDe: colorDe,
        charada: charada,
        registrosSerie: registros.take(finSerie).toList(growable: false),
      );

      final real = objetivo.fijos.isEmpty
          ? null
          : int.tryParse(objetivo.fijos.first);
      if (asesor.vacio || asesor.ranking.length < 10 ||
          real == null || real < 0 || real > 99) {
        omitidos++;
        continue;
      }

      final posicion = asesor.ranking.indexWhere((f) => f.fijo == real);
      if (posicion < 0) {
        omitidos++;
        continue;
      }

      fechaDesde ??= objetivo.date;
      fechaHasta = objetivo.date;
      evaluados++;
      for (final k in ks) {
        if (posicion < k) aciertos[k] = aciertos[k]! + 1;
      }
    }

    omitidosTotales += omitidos;
    if (evaluados == 0) continue;
    cortesTotales += evaluados;
    for (final k in ks) {
      aciertosTotales[k] = aciertosTotales[k]! + aciertos[k]!;
    }
    resultados.add(
      ResultadoSerieAsesor(
        estado: muestra.estado,
        turno: muestra.turno,
        desde: fechaDesde ?? '—',
        hasta: fechaHasta ?? '—',
        solicitados: registros.length - inicio,
        omitidos: omitidos,
        metricas: <MedidaTopAsesor>[
          for (final k in ks)
            MedidaTopAsesor(k: k, aciertos: aciertos[k]!, cortes: evaluados),
        ],
      ),
    );
  }

  return ResultadoAsesorWalkForward(
    series: resultados,
    omitidos: omitidosTotales,
    metricas: <MedidaTopAsesor>[
      for (final k in ks)
        MedidaTopAsesor(
          k: k,
          aciertos: aciertosTotales[k]!,
          cortes: cortesTotales,
        ),
    ],
  );
}


/// Primer índice cuyo sorteo pertenece al día objetivo o a uno posterior.
int _limiteAntesDe(List<Sorteo> ordenados, int orden) {
  var bajo = 0;
  var alto = ordenados.length;
  while (bajo < alto) {
    final medio = bajo + ((alto - bajo) >> 1);
    if (ordenados[medio].orden < orden) {
      bajo = medio + 1;
    } else {
      alto = medio;
    }
  }
  return bajo;
}


/// Entrada aislada basada exclusivamente en JSON y valores primitivos.
///
/// Se usa para cruzar la frontera entre isolates sin transportar objetos de
/// Flutter, callbacks de widgets, ChangeNotifier ni estado de la interfaz.
ResultadoAsesorWalkForward medirAsesorWalkForwardDesdeJson({
  required String datosJson,
  required String seriesJson,
  required String coloresJson,
  required String charadaJson,
  required bool secuencia1,
}) {
  final datosRaw = jsonDecode(datosJson);
  final seriesRaw = jsonDecode(seriesJson);
  final coloresRaw = jsonDecode(coloresJson);
  final charadaRaw = jsonDecode(charadaJson);

  final datos = Sorteo.listaDesdeJson(datosRaw);
  final series = <SerieAsesorBacktest>[
    for (final item in (seriesRaw as List))
      SerieAsesorBacktest(
        estado: item['estado'] as String,
        turno: item['turno'] as String,
        cortes: item['cortes'] as int,
      ),
  ];
  final colores = <String, int>{
    for (final entry in (coloresRaw as Map).entries)
      entry.key as String: entry.value as int,
  };
  final charada = charadaRaw is Map
      ? <String, List<String>>{
          for (final entry in charadaRaw.entries)
            if (entry.value is List)
              entry.key as String: (entry.value as List).cast<String>(),
        }
      : null;

  return medirAsesorWalkForward(
    datos: datos,
    series: series,
    secuencia1: secuencia1,
    colorDe: (fijo) {
      final valor = colores[fijo];
      return valor == null ? null : Color(valor);
    },
    charada: charada,
  );
}
