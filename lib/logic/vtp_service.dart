import 'patron_tabla.dart';
import 'vtp_actions.dart';
import 'vtp_patron_adapter.dart';
import 'vtp_blocks.dart';
import 'vtp_language.dart';
import 'vtp_statistics.dart';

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

  /// Ejecuta una fórmula sobre las apariciones reales del buscador.
  /// Solo admite la rejilla semanal por turnos; Cubabingo requiere otro adaptador.
  VtpEjecucionVisual ejecutarPatron({
    required VtpBloqueVisual condicion,
    Iterable<VtpBloqueAccion> acciones = const [],
    required PatronTabla patron,
    required Iterable<CoincidenciaPatron> coincidencias,
    required Map<String, Map<int, Map<String, String>>> indices,
  }) {
    final contextos = <VtpContexto>[];
    var posicion = 0;
    for (final coincidencia in coincidencias) {
      posicion++;
      contextos.add(VtpAdaptadorCoincidencia.desdePatron(
        patron: patron,
        coincidencia: coincidencia,
        indices: indices,
        posicion: posicion,
      ));
    }
    return ejecutar(
      condicion: condicion,
      acciones: acciones,
      apariciones: contextos,
    );
  }

  /// Ejecuta sobre coincidencias de la rejilla Cubabingo (día × mes/turno).
  VtpEjecucionVisual ejecutarPatronCubabingo({
    required VtpBloqueVisual condicion,
    Iterable<VtpBloqueAccion> acciones = const [],
    required PatronTabla patron,
    required Iterable<CoincidenciaPatron> coincidencias,
    required Map<String, Map<int, Map<String, String>>> indices,
  }) {
    final contextos = <VtpContexto>[];
    var posicion = 0;
    for (final coincidencia in coincidencias) {
      posicion++;
      contextos.add(VtpAdaptadorCoincidencia.desdePatronCubabingo(
        patron: patron,
        coincidencia: coincidencia,
        indices: indices,
        posicion: posicion,
      ));
    }
    return ejecutar(
      condicion: condicion,
      acciones: acciones,
      apariciones: contextos,
    );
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

  VtpEstadisticasRegla get estadisticas =>
      VtpEstadisticasRegla.desde(resultados);
}
