/// Rendimiento medido sobre el histórico real.
///
/// Todos los números salen de repetir la jugada en cada sorteo: se corta el
/// historial, se calcula la predicción y se compara con el resultado real.
/// No son estimaciones ni promesas: es lo que pasó en esos sorteos.
///
/// - Convergencia y métodos: 236 cortes de FL Midday/Evening, GA Midday y
///   NY Evening.
/// - Estrategias simples: 566 sorteos de las mismas loterías.
library;

class RendimientoMetodo {
  const RendimientoMetodo({
    required this.sigla,
    required this.nombre,
    required this.primera,
    required this.top3,
    required this.muestras,
  });

  final String sigla;
  final String nombre;

  /// % de veces que su primera predicción fue el fijo que salió.
  final double primera;

  /// % de veces que el fijo salió entre sus tres primeras.
  final double top3;

  final int muestras;
}

/// Con 100 fijos, acertar por azar es 1 % con una sola jugada.
const double kAzarPrimera = 1;

/// Acertar por azar teniendo tres fijos en la mano.
const double kAzarTop3 = 3;

const List<RendimientoMetodo> kRendimientoMetodos = <RendimientoMetodo>[
  RendimientoMetodo(
    sigla: 'EH',
    nombre: 'Por horario',
    primera: 2.4,
    top3: 3.4,
    muestras: 206,
  ),
  RendimientoMetodo(
    sigla: 'ARR',
    nombre: 'Hacia arriba',
    primera: 1.6,
    top3: 1.6,
    muestras: 189,
  ),
  RendimientoMetodo(
    sigla: 'LI',
    nombre: 'Lateral izquierdo',
    primera: 0.5,
    top3: 1.5,
    muestras: 195,
  ),
  RendimientoMetodo(
    sigla: 'EST',
    nombre: 'Por estado',
    primera: 0.4,
    top3: 2.1,
    muestras: 241,
  ),
  RendimientoMetodo(
    sigla: 'LD',
    nombre: 'Lateral derecho',
    primera: 0.0,
    top3: 1.0,
    muestras: 194,
  ),
];

class EstrategiaMedida {
  const EstrategiaMedida({
    required this.nombre,
    required this.descripcion,
    required this.acierto,
    required this.azar,
  });

  final String nombre;
  final String descripcion;
  final double acierto;

  /// Lo que se esperaría si el sorteo fuera completamente al azar.
  final double azar;

  double get ventaja => acierto - azar;
}

const int kMuestrasEstrategias = 566;

/// Ordenadas de mejor a peor resultado medido.
const List<EstrategiaMedida> kEstrategiasMedidas = <EstrategiaMedida>[
  EstrategiaMedida(
    nombre: 'Cuadrante dominante',
    descripcion: 'Jugar los 25 fijos del cuadrante que más salió en los '
        'últimos 50 sorteos.',
    acierto: 29.9,
    azar: 25,
  ),
  EstrategiaMedida(
    nombre: 'Solo dobles',
    descripcion: 'Jugar siempre 00, 11, 22, 33, 44, 55, 66, 77, 88 y 99.',
    acierto: 11.8,
    azar: 10,
  ),
  EstrategiaMedida(
    nombre: 'Decena caliente',
    descripcion: 'Jugar los 10 fijos de la decena más salida en 30 sorteos.',
    acierto: 11.1,
    azar: 10,
  ),
  EstrategiaMedida(
    nombre: 'Más atrasados',
    descripcion: 'Jugar los 10 fijos con más sorteos sin salir.',
    acierto: 11.0,
    azar: 10,
  ),
  EstrategiaMedida(
    nombre: 'Más salidos (30)',
    descripcion: 'Jugar los 10 fijos más repetidos en 30 sorteos.',
    acierto: 10.6,
    azar: 10,
  ),
  EstrategiaMedida(
    nombre: 'Más frecuentes',
    descripcion: 'Jugar los 10 fijos más repetidos de toda la historia.',
    acierto: 10.4,
    azar: 10,
  ),
  EstrategiaMedida(
    nombre: 'Top 10 por convergencia',
    descripcion: 'Los 10 fijos que suman más peso entre los cinco métodos.',
    acierto: 9.3,
    azar: 10,
  ),
];

/// Texto corto para acompañar cualquier porcentaje.
String leerVentaja(double ventaja) {
  if (ventaja >= 2) return 'ventaja clara';
  if (ventaja >= 0.8) return 'ventaja leve';
  if (ventaja > -0.8) return 'igual que el azar';
  return 'por debajo del azar';
}
