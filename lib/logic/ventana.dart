/// Ventana de análisis por años.
///
/// En la calle nadie analiza cuarenta años para jugar mañana: se mira el año en
/// curso y el anterior, o a lo sumo los últimos cinco. Este archivo convierte
/// esa costumbre en un parámetro explícito, para que la app no obligue a elegir
/// entre «todo el histórico» y nada.
///
/// La ventana se aplica **a la evaluación**, no al aprendizaje: si se analiza
/// 2025-2026, el modelo puede mirar todo lo anterior para calcular frecuencias
/// y atrasos, pero solo se le piden aciertos en los sorteos de la ventana. Es lo
/// que hace un analista con oficio: sabe lo viejo, mide en lo nuevo.
///
/// # El precio de recortar
///
/// Acortar la ventana cambia una cosa por otra:
///
/// - **A favor**: si el sorteo hubiera cambiado de comportamiento, la ventana
///   corta lo detectaría antes.
/// - **En contra**: menos sorteos es menos potencia. Con 3.000 cortes, un
///   método que acierte de verdad un 0,4 % más que el azar es indetectable.
///
/// Por eso la app no elige por ti: muestra la medición en la ventana que pidas
/// y, al lado, el efecto más pequeño que esa ventana puede detectar. Una
/// ventana que no puede ver la diferencia tampoco puede descartarla.
library;

import 'backtest.dart' show SerieFijos;

/// Rango de años, con ambos extremos incluidos.
class VentanaAnios {
  const VentanaAnios({this.desde, this.hasta, required this.etiqueta});

  /// Primer año incluido. `null` significa «desde el principio del archivo».
  final int? desde;

  /// Último año incluido. `null` significa «hasta el último sorteo».
  final int? hasta;

  /// Nombre corto para la interfaz.
  final String etiqueta;

  /// Todo el histórico disponible.
  static const VentanaAnios todo =
      VentanaAnios(etiqueta: 'Todo el histórico');

  /// El año en curso y el anterior. Es la ventana que se usa para jugar.
  factory VentanaAnios.actualYAnterior(int anioActual) => VentanaAnios(
        desde: anioActual - 1,
        hasta: anioActual,
        etiqueta: '$anioActual y ${anioActual - 1}',
      );

  /// Los últimos `anios` años, contando el último que haya en los datos.
  factory VentanaAnios.ultimos(int ultimoAnio, int anios) {
    final n = anios < 1 ? 1 : anios;
    return VentanaAnios(
      desde: ultimoAnio - n + 1,
      hasta: ultimoAnio,
      etiqueta: n == 1 ? '$ultimoAnio' : 'Últimos $n años',
    );
  }

  /// Un año suelto.
  factory VentanaAnios.anio(int anio) =>
      VentanaAnios(desde: anio, hasta: anio, etiqueta: '$anio');

  bool get esTodo => desde == null && hasta == null;

  /// Años que cubre, si se conocen los extremos.
  int get cantidadDeAnios {
    if (desde == null || hasta == null) return 0;
    return hasta! - desde! + 1;
  }

  bool contiene(int anio) {
    if (desde != null && anio < desde!) return false;
    if (hasta != null && anio > hasta!) return false;
    return true;
  }

  /// `true` si el año queda antes de la ventana (solo sirve para aprender).
  bool esAnterior(int anio) => desde != null && anio < desde!;

  /// `true` si el año queda después de la ventana.
  bool esPosterior(int anio) => hasta != null && anio > hasta!;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'desde': desde,
        'hasta': hasta,
        'etiqueta': etiqueta,
      };

  static VentanaAnios? fromJson(Map<String, dynamic> json) {
    final desde = json['desde'];
    final hasta = json['hasta'];
    if (desde != null && desde is! int) return null;
    if (hasta != null && hasta is! int) return null;
    final etiqueta = json['etiqueta'];
    return VentanaAnios(
      desde: desde as int?,
      hasta: hasta as int?,
      etiqueta: etiqueta is String ? etiqueta : 'Ventana',
    );
  }

  @override
  String toString() => etiqueta;
}

/// Recorta una serie para quedarse solo con los sorteos de la ventana.
///
/// Se usa para auditar la ventana sin arrastrar el resto del archivo.
SerieFijos recortarSerie(SerieFijos serie, VentanaAnios ventana) {
  if (ventana.esTodo) return serie;
  final fijos = <int>[];
  final anios = <int>[];
  final ordenes = <int>[];
  final turnos = <String>[];
  for (var i = 0; i < serie.longitud; i++) {
    if (!ventana.contiene(serie.anios[i])) continue;
    fijos.add(serie.fijos[i]);
    anios.add(serie.anios[i]);
    ordenes.add(serie.ordenes[i]);
    turnos.add(serie.turnos[i]);
  }
  return SerieFijos(
    estado: serie.estado,
    turno: serie.turno,
    fijos: fijos,
    anios: anios,
    ordenes: ordenes,
    turnos: turnos,
  );
}

/// Recorta todas las series y descarta las que queden vacías.
List<SerieFijos> recortarSeries(List<SerieFijos> series, VentanaAnios ventana) {
  if (ventana.esTodo) return series;
  final salida = <SerieFijos>[];
  for (final serie in series) {
    final recortada = recortarSerie(serie, ventana);
    if (recortada.longitud >= 10) salida.add(recortada);
  }
  return salida;
}

/// Año más reciente que aparece en las series.
int ultimoAnioDe(List<SerieFijos> series) {
  var maximo = 0;
  for (final serie in series) {
    for (final anio in serie.anios) {
      if (anio > maximo) maximo = anio;
    }
  }
  return maximo;
}
