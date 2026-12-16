import 'vtp_language.dart';

/// Resultado de evaluar una expresión sobre una aparición concreta.
///
/// Un error en una aparición queda aislado y no interrumpe las demás.
class VtpResultadoAparicion {
  const VtpResultadoAparicion._({
    required this.indice,
    this.valor,
    this.error,
  });

  final int indice;
  final VtpValor? valor;
  final String? error;

  bool get exitosa => error == null && valor != null;

  /// Devuelve null si hubo error o si el resultado no es lógico.
  bool? get condicion {
    if (!exitosa || valor!.tipo != VtpTipoDato.logico) return null;
    return valor!.booleano;
  }
}

/// Resultados ordenados de una ejecución por lote.
class VtpResultadoLote {
  VtpResultadoLote(Iterable<VtpResultadoAparicion> resultados)
      : resultados = List.unmodifiable(resultados);

  final List<VtpResultadoAparicion> resultados;

  int get total => resultados.length;
  int get exitosas => resultados.where((r) => r.exitosa).length;
  int get errores => total - exitosas;
  int get aceptadas => resultados.where((r) => r.condicion == true).length;
  int get rechazadas => resultados.where((r) => r.condicion == false).length;
}

/// Motor determinista que aplica el mismo AST a contextos independientes.
///
/// Cada contexto representa una aparición/rejilla coincidente distinta. El
/// motor no conoce la geometría ni modifica los datos de las rejillas: delega
/// la resolución al contexto correspondiente.
class VtpMotorEvaluacion {
  const VtpMotorEvaluacion({VtpInterprete interprete = const VtpInterprete()})
      : _interprete = interprete;

  final VtpInterprete _interprete;

  /// Evalúa una expresión en cada aparición, conservando el orden de entrada.
  /// Los errores VTP se registran por aparición y no cancelan el lote.
  VtpResultadoLote evaluar(
    VtpExpresion expresion,
    Iterable<VtpContexto> apariciones,
  ) {
    final resultados = <VtpResultadoAparicion>[];
    var indice = 0;
    for (final contexto in apariciones) {
      indice++;
      try {
        resultados.add(VtpResultadoAparicion._(
          indice: indice,
          valor: _interprete.evaluar(expresion, contexto),
        ));
      } on VtpError catch (error) {
        resultados.add(VtpResultadoAparicion._(
          indice: indice,
          error: error.mensaje,
        ));
      }
    }
    return VtpResultadoLote(resultados);
  }

  /// Evalúa una condición. Un resultado no lógico se considera error de esa
  /// aparición, nunca una aceptación/rechazo implícito.
  VtpResultadoLote evaluarCondiciones(
    VtpExpresion condicion,
    Iterable<VtpContexto> apariciones,
  ) {
    final resultados = <VtpResultadoAparicion>[];
    var indice = 0;
    for (final contexto in apariciones) {
      indice++;
      try {
        final valor = _interprete.evaluar(condicion, contexto);
        if (valor.tipo != VtpTipoDato.logico) {
          throw const VtpError(
            'La condición debe producir verdadero o falso.',
          );
        }
        resultados.add(VtpResultadoAparicion._(
          indice: indice,
          valor: valor,
        ));
      } on VtpError catch (error) {
        resultados.add(VtpResultadoAparicion._(
          indice: indice,
          error: error.mensaje,
        ));
      }
    }
    return VtpResultadoLote(resultados);
  }
}
