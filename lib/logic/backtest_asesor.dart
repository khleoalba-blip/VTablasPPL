/// Backtest temporal del asesor completo.
///
/// Cada predicción se calcula con el historial disponible hasta el sorteo
/// anterior. El resultado evaluado nunca forma parte de los datos entregados
/// a [asesorar].
library;

import 'dart:math' as math;
import 'dart:ui' show Color;

import '../models/sorteo.dart';
import 'asesor.dart';

/// Una serie y la cantidad de resultados recientes que se quieren evaluar.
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

/// Medición de una lista Top-K frente al baseline uniforme de 00–99.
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

  /// En una urna uniforme, elegir K fijos de 100 acierta K %.
  double get azar => k.toDouble();

  double get excesoSobreAzar => tasa - azar;

  /// Desviación descriptiva frente al baseline binomial uniforme.
  /// No sustituye una validación con corrección por pruebas múltiples.
  double get zVsAzar {
    if (cortes == 0) return 0;
    final p = k / 100;
    final error = math.sqrt(p * (1 - p) / cortes);
    if (error == 0) return 0;
    return (aciertos / cortes - p) / error;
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
    final margen = z *
        math.sqrt((p * (1 - p) / n) + (z2 / (4 * n * n))) /
        divisor;
    return (superior ? centro + margen : centro - margen) * 100;
  }
}

/// Resultado de una serie individual.
class ResultadoSerieAsesor {
  const ResultadoSerieAsesor({
    required this.estado,
    required this.turno,
    required this.desde,
    required this.hasta,
    required this.metricas,
  });

  final String estado;
  final String turno;
  final String desde;
  final String hasta;
  final List<MedidaTopAsesor> metricas;

  int get cortes => metricas.isEmpty ? 0 : metricas.first.cortes;
}

/// Resultado agregado de todas las series evaluadas.
class ResultadoAsesorWalkForward {
  const ResultadoAsesorWalkForward({
    required this.series,
    required this.metricas,
  });

  final List<ResultadoSerieAsesor> series;
  final List<MedidaTopAsesor> metricas;

  int get cortes => metricas.isEmpty ? 0 : metricas.first.cortes;
}

/// Ejecuta un backtest walk-forward del ranking completo de [asesorar].
///
/// [charada] y [colorDe] permiten reproducir esas fuentes cuando estén
/// disponibles. Si no se pasan, el estudio se ejecuta sin esas fuentes
/// opcionales. El historial entregado al asesor termina siempre antes del
/// resultado que se está evaluando.
ResultadoAsesorWalkForward medirAsesorWalkForward({
  required List<Sorteo> datos,
  required List<SerieAsesorBacktest> series,
  bool secuencia1 = false,
  Color? Function(String fijo)? colorDe,
  Map<String, List<({int fijo, String palabra})>>? charada,
}) {
  const ks = <int>[1, 3, 5, 10];
  final resultados = <ResultadoSerieAsesor>[];
  final aciertosTotales = <int, int>{for (final k in ks) k: 0};
  var cortesTotales = 0;

  for (final muestra in series) {
    if (muestra.cortes <= 0) continue;
    final registros = datos
        .where((s) => s.state == muestra.estado && s.draw == muestra.turno)
        .toList()
      ..sort((a, b) => a.orden.compareTo(b.orden));

    // El asesor exige 300 resultados previos y se necesita uno posterior.
    if (registros.length < 301) continue;
    final inicio = math.max(299, registros.length - muestra.cortes - 1).toInt();
    final aciertos = <int, int>{for (final k in ks) k: 0};
    var evaluados = 0;
    String? fechaDesde;

    for (var i = inicio; i < registros.length - 1; i++) {
      final historial = registros.sublist(0, i + 1);
      final asesor = asesorar(
        datos: historial,
        estado: muestra.estado,
        turno: muestra.turno,
        secuencia1: secuencia1,
        colorDe: colorDe,
        charada: charada,
      );
      if (asesor.vacio || asesor.ranking.length < 10) continue;

      final real = int.tryParse(registros[i + 1].fijos.first);
      if (real == null || real < 0 || real > 99) continue;
      final posicion = asesor.ranking.indexWhere((f) => f.fijo == real);
      if (posicion < 0) continue;

      fechaDesde ??= registros[i + 1].date;
      evaluados++;
      for (final k in ks) {
        if (posicion < k) aciertos[k] = aciertos[k]! + 1;
      }
    }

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
        hasta: registros.last.date,
        metricas: <MedidaTopAsesor>[
          for (final k in ks)
            MedidaTopAsesor(k: k, aciertos: aciertos[k]!, cortes: evaluados),
        ],
      ),
    );
  }

  return ResultadoAsesorWalkForward(
    series: resultados,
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
