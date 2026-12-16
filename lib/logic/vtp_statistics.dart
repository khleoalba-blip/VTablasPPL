import 'vtp_actions.dart';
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


/// Resumen de los valores calculados por una regla VTP.
/// Cada clave se analiza por separado; nunca mezcla salidas distintas.
class VtpEstadisticasCalculo {
  const VtpEstadisticasCalculo({
    required this.clave,
    required this.resultadosNumericos,
    required this.suma,
    required this.minimo,
    required this.maximo,
    required this.promedio,
  });

  final String clave;
  final int resultadosNumericos;
  final num suma;
  final num? minimo;
  final num? maximo;
  final double? promedio;
}

/// Resumen de una serie concreta del lote: estado y turno.
class VtpEstadisticasSerie {
  const VtpEstadisticasSerie({
    required this.estado,
    required this.turno,
    required this.total,
    required this.aceptadas,
    required this.rechazadas,
    required this.errores,
  });

  final String estado;
  final String turno;
  final int total;
  final int aceptadas;
  final int rechazadas;
  final int errores;

  double get tasaAceptacion => total == 0 ? 0 : aceptadas / total * 100;
}

/// Estadísticas del lote de reglas que ejecuta el laboratorio visual.
/// Además del agregado, conserva la comparación separada por estado y turno.
class VtpEstadisticasRegla {
  VtpEstadisticasRegla._({
    required this.total,
    required this.aceptadas,
    required this.rechazadas,
    required this.errores,
    required this.calculos,
    required this.porSerie,
  });

  factory VtpEstadisticasRegla.desde(VtpLoteRegla lote) {
    final valoresPorClave = <String, List<num>>{};
    final grupos = <String, List<VtpResultadoRegla>>{};
    for (final resultado in lote.resultados) {
      final estado = resultado.estado == null ? '—' : resultado.estado!;
      final turno = resultado.turno == null ? '—' : resultado.turno!;
      (grupos['$estado|$turno'] ??= <VtpResultadoRegla>[]).add(resultado);
      if (resultado.estado != null &&
          resultado.estado != '—' &&
          resultado.estado != '') {
        // Las métricas numéricas solo se agregan desde ejecuciones aceptadas.
      }
      if (resultado.estado == VtpEstadoAparicion.error) continue;
      if (resultado.estado != VtpEstadoAparicion.aceptada) continue;
      for (final calculo in resultado.calculos) {
        if (!calculo.valor.esNumerico) continue;
        valoresPorClave.putIfAbsent(calculo.clave, () => <num>[])
            .add(calculo.valor.numero);
      }
    }

    final calculos = <String, VtpEstadisticasCalculo>{};
    for (final entrada in valoresPorClave.entries) {
      final valores = entrada.value;
      final suma = valores.fold<num>(0, (total, valor) => total + valor);
      num? minimo;
      num? maximo;
      for (final valor in valores) {
        if (minimo == null || valor < minimo) minimo = valor;
        if (maximo == null || valor > maximo) maximo = valor;
      }
      calculos[entrada.key] = VtpEstadisticasCalculo(
        clave: entrada.key,
        resultadosNumericos: valores.length,
        suma: suma,
        minimo: minimo,
        maximo: maximo,
        promedio: valores.isEmpty ? null : suma / valores.length,
      );
    }

    final porSerie = <String, VtpEstadisticasSerie>{};
    for (final entrada in grupos.entries) {
      final resultados = entrada.value;
      final primero = resultados.first;
      porSerie[entrada.key] = VtpEstadisticasSerie(
        estado: primero.estado ?? '—',
        turno: primero.turno ?? '—',
        total: resultados.length,
        aceptadas: resultados.where((r) => r.estado == VtpEstadoAparicion.aceptada).length,
        rechazadas: resultados.where((r) => r.estado == VtpEstadoAparicion.rechazada).length,
        errores: resultados.where((r) => r.estado == VtpEstadoAparicion.error).length,
      );
    }

    return VtpEstadisticasRegla._(
      total: lote.total,
      aceptadas: lote.aceptadas,
      rechazadas: lote.rechazadas,
      errores: lote.errores,
      calculos: Map.unmodifiable(calculos),
      porSerie: Map.unmodifiable(porSerie),
    );
  }

  final int total;
  final int aceptadas;
  final int rechazadas;
  final int errores;
  final Map<String, VtpEstadisticasCalculo> calculos;
  final Map<String, VtpEstadisticasSerie> porSerie;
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
