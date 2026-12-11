/// Rendimiento medido sobre el histórico real.
///
/// Todos los números salen de repetir la jugada en cada sorteo: se corta el
/// historial, se calcula la predicción y se compara con el resultado real.
/// No son estimaciones ni promesas: es lo que pasó en esos sorteos.
///
/// **Los valores concretos viven en `rendimiento_medido.dart`, que genera el
/// backtest.** Antes estaban escritos a mano con 236 cortes; con 60.000 el
/// resultado se movió justo a donde manda la teoría: al azar.
///
/// La consecuencia práctica está en una línea: si todo late al azar y el pago
/// del fijo es 80, cada peso jugado devuelve 0,80. Ninguna estrategia cambia
/// eso; lo único que cambia el ROI es el pago.
library;

export 'rendimiento_medido.dart';

/// Con 100 fijos, acertar por azar es 1 % con una sola jugada.
const double kAzarPrimera = 1;

/// Acertar por azar teniendo tres fijos en la mano.
const double kAzarTop3 = 3;

/// Acertar por azar teniendo diez fijos en la mano.
const double kAzarTop10 = 10;

/// Cuántos fijos adicionales hacen falta para que una ventaja sea real.
///
/// Con pago 80 y 100 fijos, cada casilla debe salir más de 1,25 % de las
/// veces solo para empatar. Ninguna serie del histórico se acerca.
const double kVentajaNecesaria = 1.25;

class RendimientoMetodo {
  const RendimientoMetodo({
    required this.sigla,
    required this.nombre,
    required this.primera,
    required this.top3,
    required this.top10,
    required this.candidatos,
    required this.muestras,
    required this.z,
    required this.coincidencias,
    required this.roiTop1,
  });

  final String sigla;
  final String nombre;

  /// % de veces que su primera predicción fue el fijo que salió.
  final double primera;

  /// % de veces que el fijo salió entre sus tres primeras.
  final double top3;

  /// % de veces que el fijo salió entre sus diez primeras.
  final double top10;

  /// Candidatos que devuelve el método en cada corte, en promedio.
  ///
  /// Es el dato que hace honesto el `top3`: si el método devuelve dos
  /// candidatos, acertar «uno de los tres primeros» no es lo mismo que
  /// acertar uno de tres.
  final double candidatos;

  final int muestras;

  /// Desvíos estándar respecto del azar en la primera posición.
  final double z;

  /// Coincidencias históricas promedio por predicción.
  final double coincidencias;

  /// ROI por peso jugando solo su primera predicción.
  final double roiTop1;

  /// Diferencia entre lo medido y el azar, en puntos porcentuales.
  double get ventaja => primera - kAzarPrimera;

  /// Azar dentro de la lista real que devuelve el método.
  double get azarTop3 => candidatos < 3 ? candidatos : 3;

  /// `true` solo si la ventaja es estadísticamente sólida.
  bool get superaElAzar => z >= 2 && ventaja > 0;

  /// Cuántas veces hay que jugar para esperar un acierto.
  double get sorteosPorAcierto => primera <= 0 ? double.infinity : 100 / primera;
}

class EstrategiaMedida {
  const EstrategiaMedida({
    required this.nombre,
    required this.descripcion,
    required this.acierto,
    required this.azar,
    required this.roi,
    required this.z,
    required this.p,
    required this.muestras,
  });

  final String nombre;
  final String descripcion;
  final double acierto;

  /// Lo que se esperaría si el sorteo fuera completamente al azar.
  final double azar;

  /// ROI por peso jugado con pago 80.
  final double roi;

  /// Desvíos estándar respecto del azar.
  final double z;

  /// p-valor de dos colas contra la hipótesis de sorteo justo.
  final double p;

  final int muestras;

  double get ventaja => acierto - azar;

  bool get superaElAzar => z >= 2 && p < 0.05;
}

/// Texto corto para acompañar cualquier porcentaje.
///
/// La escala cambia respecto de la versión anterior: con 60.000 sorteos, una
/// ventaja de 2 puntos sería un hallazgo histórico, no un «claro».
String leerVentaja(double ventaja, {double? z}) {
  final desvios = z ?? 0;
  if (ventaja >= 5) return 'hallazgo: revisar la fuente de datos';
  if (desvios.abs() >= 3) return 'señal fuerte';
  if (desvios.abs() >= 2) return 'posible señal';
  if (ventaja.abs() < 0.3) return 'igual que el azar';
  return 'diferencia sin significación';
}

/// Advertencia que acompaña a cualquier tabla de rendimiento.
const String kAvisoRendimiento =
    'Estos números no predicen el próximo sorteo: describen lo que pasó. '
    'Con un sorteo justo, cualquier método rinde lo mismo que el azar y con '
    'pago 80 se pierde 20 % por peso jugado.';
