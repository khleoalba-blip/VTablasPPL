import 'vtp_actions.dart';
import 'vtp_blocks.dart';
import 'vtp_language.dart';

/// Puente de ejecución entre los bloques del editor y el motor VTP.
///
/// Recibe contextos reales preparados para cada coincidencia. No crea datos
/// de ejemplo, no modifica las rejillas y conserva el aislamiento de errores
/// por aparición implementado por [VtpReglaResultado].
class VtpServicioEjecucionVisual {
  const VtpServicioEjecucionVisual({
    VtpCompiladorVisual compilador = const VtpCompiladorVisual(),
  }) : _compilador = compilador;

  final VtpCompiladorVisual _compilador;

  /// Compila la regla visual y la ejecuta sobre los contextos recibidos.
  ///
  /// Si la compilación falla, propaga [VtpError]. Los errores de evaluación
  /// quedan registrados individualmente en el lote de resultados.
  VtpEjecucionVisual ejecutar({
    required VtpBloqueVisual condicion,
    Iterable<VtpBloqueAccion> acciones = const [],
    required Iterable<VtpContexto> apariciones,
  }) {
    final regla = _compilador.compilarRegla(
      condicion: condicion,
      acciones: acciones,
    );
    final resultados = regla.evaluar(apariciones);
    return VtpEjecucionVisual._(regla: regla, resultados: resultados);
  }
}

/// Regla compilada y resultados de su ejecución, sin mutar los datos fuente.
class VtpEjecucionVisual {
  const VtpEjecucionVisual._({
    required this.regla,
    required this.resultados,
  });

  final VtpReglaResultado regla;
  final VtpLoteRegla resultados;
}
