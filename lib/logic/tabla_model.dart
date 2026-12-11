import 'dart:ui' show Color;

/// Celda genérica de una tabla. La misma estructura se usa para pintar en
/// pantalla y para generar el PNG, así lo que ves es lo que exportas.
class CeldaTabla {
  const CeldaTabla({
    this.texto = '',
    this.fondo,
    this.colorTexto,
    this.span = 1,
    this.negrita = false,
    this.borde = true,
    this.clave,
  });

  final String texto;
  final Color? fondo;
  final Color? colorTexto;
  final int span;
  final bool negrita;
  final bool borde;

  /// `aaaammdd|turno` cuando la casilla es un sorteo. Nulo en las etiquetas.
  ///
  /// La usan el modo patrón y sus resultados; el PNG y el Excel la ignoran.
  final String? clave;
}

class TablaExportable {
  const TablaExportable({
    required this.titulo,
    required this.anchos,
    required this.altoFila,
    required this.filas,
    this.fondoTitulo,
    this.colorTitulo,
  });

  final String titulo;
  final List<double> anchos;
  final double altoFila;
  final List<List<CeldaTabla>> filas;
  final Color? fondoTitulo;
  final Color? colorTitulo;

  double get anchoTotal => anchos.fold<double>(0, (a, b) => a + b);
}
