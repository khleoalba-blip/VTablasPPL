import 'vtp_engine.dart';
import 'vtp_language.dart';

/// Resumen agregado de una ejecución. Solo considera resultados numéricos
/// exitosos para las métricas de suma, mínimo, máximo y promedio.
class VtpEstadisticasLote {
  VtpEstadisticasLote._({
    required this.total,
    required this.aceptadas,
    required this.rechazadas,
    required this.errores,
    required this.resultadosNumericos,
    required this.suma,
    required this.minimo,
    required this.maximo,
    required this.promedio,
  });

  factory VtpEstadisticasLote.desde(VtpResultadoLote lote) {
    final valores = lote.resultados
        .where((r) => r.exitosa && r.valor!.esNumerico)
        .map((r) => r.valor!.numero)
        .toList(growable: false);
    final suma = valores.fold<num>(0, (total, valor) => total + valor);
    num? minimo;
    num? maximo;
    for (final valor in valores) {
      if (minimo == null || valor < minimo) minimo = valor;
      if (maximo == null || valor > maximo) maximo = valor;
    }
    return VtpEstadisticasLote._(
      total: lote.total,
      aceptadas: lote.aceptadas,
      rechazadas: lote.rechazadas,
      errores: lote.errores,
      resultadosNumericos: valores.length,
      suma: suma,
      minimo: minimo,
      maximo: maximo,
      promedio: valores.isEmpty ? null : suma / valores.length,
    );
  }

  final int total;
  final int aceptadas;
  final int rechazadas;
  final int errores;
  final int resultadosNumericos;
  final num suma;
  final num? minimo;
  final num? maximo;
  final double? promedio;
}

/// Operaciones que reciben la geometría ya resuelta por el adaptador.
/// El núcleo no presupone filas, columnas ni una forma de rejilla concreta.
class VtpOperacionesRejilla {
  const VtpOperacionesRejilla._();

  /// Suma una lista explícita de referencias dentro de una aparición.
  ///
  /// La lista debe contener al menos una referencia y todos sus valores
  /// deben ser numéricos. Las referencias relativas se resuelven mediante
  /// el contexto de esa aparición.
  static VtpValor sumarReferencias(
    VtpContexto contexto,
    Iterable<String> referencias,
  ) {
    final lista = referencias.toList(growable: false);
    if (lista.isEmpty) {
      throw const VtpError('Se requiere al menos una referencia para sumar.');
    }

    num suma = 0;
    var contieneDecimal = false;
    for (final referencia in lista) {
      final valor = contexto.resolver(referencia);
      if (!valor.esNumerico) {
        throw VtpError('La referencia $referencia no contiene un valor numérico.');
      }
      suma += valor.numero;
      contieneDecimal |= valor.tipo == VtpTipoDato.decimal;
    }

    return contieneDecimal
        ? VtpValor.decimal(suma)
        : VtpValor.entero(suma.toInt());
  }
}
