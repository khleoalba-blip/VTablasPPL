/// Medidas que se calculan con los datos cargados, no con constantes.
///
/// Las dos responden a la misma idea: si el número que muestra la pantalla
/// sale de una tabla generada hace meses, deja de ser cierto en cuanto entran
/// sorteos nuevos. Aquí se recalcula con lo que hay en el teléfono.
library;

import 'dart:math' as math;

import '../models/sorteo.dart';
import 'prediccion.dart';

/// Acierto de una ventana del cuadrante dominante.
class CuadranteMedido {
  const CuadranteMedido({
    required this.ventana,
    required this.cortes,
    required this.acierto,
    required this.z,
  });

  /// Sorteos que se miran para elegir el cuadrante dominante.
  final int ventana;

  /// Cortes evaluados.
  final int cortes;

  /// Acierto en porcentaje (el azar es 25 %).
  final double acierto;

  /// Desvíos estándar sobre el 25 %.
  final double z;

  bool get seApartaDelAzar => z.abs() >= 2;

  String get veredicto {
    if (cortes < 300) return 'muestra corta: no dice nada';
    if (!seApartaDelAzar) return 'dentro del azar';
    return z > 0 ? 'por encima del azar' : 'por debajo del azar';
  }
}

/// Prueba varias ventanas del cuadrante dominante sobre la misma serie.
///
/// Devuelve una fila por ventana, con el acierto y su z. Se calcula con los
/// sorteos del final de la serie: cada corte elige el cuadrante con más
/// salidas en los `ventana` sorteos anteriores y comprueba el siguiente.
List<CuadranteMedido> medirCuadrantes(
  List<int> fijos, {
  List<int> ventanas = const <int>[20, 30, 50, 100, 200],
  int maxCortes = 2000,
}) {
  final salida = <CuadranteMedido>[];
  for (final ventana in ventanas) {
    if (fijos.length <= ventana + 50) continue;

    final desde = math.max(ventana, fijos.length - maxCortes);
    var aciertos = 0;
    var cortes = 0;

    // Inicializa una vez la ventana y la desliza: O(cortes), no
    // O(cortes × ventana). Se conserva el desempate original a favor del
    // cuadrante de menor número.
    final conteo = List<int>.filled(4, 0);
    for (var j = desde - ventana; j < desde; j++) {
      conteo[MotorPrediccion.cuadranteDe(fijos[j]) - 1]++;
    }
    for (var t = desde; t < fijos.length; t++) {
      var dominante = 1;
      for (var q = 2; q <= 4; q++) {
        if (conteo[q - 1] > conteo[dominante - 1]) dominante = q;
      }
      cortes++;
      if (MotorPrediccion.cuadranteDe(fijos[t]) == dominante) aciertos++;

      // Para el siguiente corte sale el más antiguo y entra el actual.
      if (t + 1 < fijos.length) {
        conteo[MotorPrediccion.cuadranteDe(fijos[t - ventana]) - 1]--;
        conteo[MotorPrediccion.cuadranteDe(fijos[t]) - 1]++;
      }
    }

    if (cortes == 0) continue;
    final p = aciertos / cortes;
    final se = math.sqrt(p * (1 - p) / cortes);
    final z = se == 0 ? 0.0 : (p - 0.25) / se;
    salida.add(
      CuadranteMedido(
        ventana: ventana,
        cortes: cortes,
        acierto: p * 100,
        z: z.toDouble(),
      ),
    );
  }
  return salida;
}

/// Fijos de una serie, en orden y sin huecos.
List<int> fijosDe(List<Sorteo> datos, String estado, String turno) {
  final lista = <int>[];
  for (final sorteo in datos) {
    if (sorteo.state != estado || sorteo.draw != turno) continue;
    if (sorteo.fijos.isEmpty) continue;
    final fijo = int.tryParse(sorteo.fijos.first);
    if (fijo != null) lista.add(fijo);
  }
  return lista;
}

/// Acierto medido del motor, calculado ahora sobre los últimos cortes.
class EficienciaViva {
  const EficienciaViva({
    required this.cortes,
    required this.primera,
    required this.top3,
    required this.desde,
    required this.hasta,
  });

  final int cortes;

  /// Porcentaje de acierto del fijo de más peso.
  final double primera;

  /// Porcentaje de acierto cuando el fijo real cae entre los tres primeros.
  final double top3;

  final String desde;
  final String hasta;

  static const EficienciaViva vacia = EficienciaViva(
    cortes: 0,
    primera: 0,
    top3: 0,
    desde: '—',
    hasta: '—',
  );

  bool get hayDatos => cortes > 0;
}

/// Recorre los últimos [cortes] sorteos y mide qué habría acertado el motor.
///
/// Es la medición de verdad: se corta el histórico antes de cada sorteo, se
/// calcula la predicción con lo anterior y se compara con lo que salió. Cuesta
/// recorrer la serie varias veces, así que se limita a los últimos cortes.
EficienciaViva medirEficienciaViva({
  required List<Sorteo> datos,
  required String estado,
  required String turno,
  int cortes = 40,
}) {
  final registros = datos
      .where((s) => s.state == estado && s.draw == turno)
      .toList()
    ..sort((a, b) => a.orden.compareTo(b.orden));

  if (registros.length < 500 || cortes < 10) return EficienciaViva.vacia;

  final desde = registros.length - cortes;
  var aciertosPrimera = 0;
  var aciertosTop3 = 0;
  var evaluados = 0;

  for (var i = desde; i < registros.length; i++) {
    final previos = registros.sublist(0, i);
    if (previos.length < 300) continue;

    final convergencia = MotorPrediccion(datos: previos).calcular(
      estado: estado,
      turno: turno,
    );
    if (convergencia.top.isEmpty) continue;

    final real = int.tryParse(registros[i].fijos.first);
    if (real == null) continue;

    evaluados++;
    if (convergencia.top.first.fijo == real) aciertosPrimera++;
    if (convergencia.top.take(3).any((f) => f.fijo == real)) aciertosTop3++;
  }

  if (evaluados == 0) return EficienciaViva.vacia;

  return EficienciaViva(
    cortes: evaluados,
    primera: aciertosPrimera / evaluados * 100,
    top3: aciertosTop3 / evaluados * 100,
    desde: registros[desde].date,
    hasta: registros.last.date,
  );
}
