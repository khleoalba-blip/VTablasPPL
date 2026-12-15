/// Núcleo del lenguaje VTP (VTablas Programming).
///
/// Esta primera versión define un AST tipado y un intérprete seguro. No genera
/// código Dart ni ejecuta expresiones arbitrarias.
library;

enum VtpTipoDato { entero, decimal, digito, fijo, logico, fecha, turno, posicion }

class VtpError implements Exception {
  const VtpError(this.mensaje);
  final String mensaje;

  @override
  String toString() => 'VtpError: $mensaje';
}

/// Valor tipado del lenguaje. Los dígitos y fijos se conservan como texto para
/// no perder ceros iniciales.
class VtpValor {
  const VtpValor._(this.tipo, this.valor);

  final VtpTipoDato tipo;
  final Object valor;

  factory VtpValor.entero(int valor) => VtpValor._(VtpTipoDato.entero, valor);

  factory VtpValor.decimal(num valor) {
    if (!valor.isFinite) throw const VtpError('El número debe ser finito.');
    return VtpValor._(VtpTipoDato.decimal, valor.toDouble());
  }

  factory VtpValor.digito(String valor) {
    if (!RegExp(r'^\d$').hasMatch(valor)) {
      throw const VtpError('Un dígito debe contener exactamente un número.');
    }
    return VtpValor._(VtpTipoDato.digito, valor);
  }

  factory VtpValor.fijo(String valor) {
    if (!RegExp(r'^\d{2}$').hasMatch(valor)) {
      throw const VtpError('Un fijo debe contener exactamente dos dígitos.');
    }
    return VtpValor._(VtpTipoDato.fijo, valor);
  }

  factory VtpValor.logico(bool valor) => VtpValor._(VtpTipoDato.logico, valor);

  factory VtpValor.turno(String valor) {
    final normalizado = valor.trim();
    if (normalizado.isEmpty) throw const VtpError('El turno no puede estar vacío.');
    return VtpValor._(VtpTipoDato.turno, normalizado);
  }

  factory VtpValor.posicion(int valor) {
    if (valor < 1) throw const VtpError('La posición debe ser un entero positivo.');
    return VtpValor._(VtpTipoDato.posicion, valor);
  }

  /// Fecha civil sin depender de la hora ni de la zona horaria.
  factory VtpValor.fecha(DateTime valor) => VtpValor._(
        VtpTipoDato.fecha, DateTime(valor.year, valor.month, valor.day));

  bool get esNumerico =>
      tipo == VtpTipoDato.entero ||
      tipo == VtpTipoDato.decimal ||
      tipo == VtpTipoDato.digito;

  num get numero {
    if (!esNumerico) throw VtpError('Se esperaba un número y se recibió $tipo.');
    return switch (tipo) {
      VtpTipoDato.entero => valor as int,
      VtpTipoDato.decimal => valor as double,
      VtpTipoDato.digito => int.parse(valor as String),
      _ => throw const VtpError('Tipo numérico no válido.'),
    };
  }

  bool get booleano {
    if (tipo != VtpTipoDato.logico) {
      throw const VtpError('Se esperaba un valor lógico.');
    }
    return valor as bool;
  }

  @override
  String toString() => '$tipo($valor)';
}

/// Expresiones admitidas por VTP. La interfaz construirá estos nodos; el
/// usuario no podrá introducir código ejecutable.
sealed class VtpExpresion {
  const VtpExpresion();
}

class VtpConstante extends VtpExpresion {
  const VtpConstante(this.valor);
  final VtpValor valor;
}

/// Referencia como A2, A2.1 o A2.2. La columna es A-G y la fila comienza en 1.
class VtpReferencia extends VtpExpresion {
  const VtpReferencia(this.referencia);
  final String referencia;
}

enum VtpCampoContexto { fecha, turno, posicion }

/// Referencia a metadatos de la aparición que se está evaluando.
class VtpReferenciaCampo extends VtpExpresion {
  const VtpReferenciaCampo(this.campo);
  final VtpCampoContexto campo;
}

enum VtpOperador {
  sumar, restar, multiplicar, dividir, modulo,
  mayor, menor, mayorIgual, menorIgual, igual, distinto, y, o,
}

class VtpBinaria extends VtpExpresion {
  const VtpBinaria(this.izquierda, this.operador, this.derecha);
  final VtpExpresion izquierda;
  final VtpOperador operador;
  final VtpExpresion derecha;
}

enum VtpFuncion {
  decena, terminal, esDigito, esPareja, esPar, esImpar, sumaCifras,
  diaSemana, diaMes, mes, semanaAnio,
}

/// Llamada a una función integrada y tipada de VTP.
class VtpLlamada extends VtpExpresion {
  const VtpLlamada(this.funcion, this.argumento);
  final VtpFuncion funcion;
  final VtpExpresion argumento;
}

class VtpNegacion extends VtpExpresion {
  const VtpNegacion(this.expresion);
  final VtpExpresion expresion;
}

class VtpCondicional extends VtpExpresion {
  const VtpCondicional({
    required this.condicion,
    required this.siVerdadero,
    required this.siFalso,
  });
  final VtpExpresion condicion;
  final VtpExpresion siVerdadero;
  final VtpExpresion siFalso;
}

/// Contexto inmutable de UNA aparición. El buscador crea uno por cada
/// rejilla coincidente, con sus propias casillas y metadatos.
class VtpContexto {
  VtpContexto({
    required Map<String, VtpValor> casillas,
    Map<String, String> referenciasRelativas = const {},
    DateTime? fecha,
    String? turno,
    int? posicion,
  })  : casillas = Map<String, VtpValor>.unmodifiable(casillas),
        referenciasRelativas =
            Map<String, String>.unmodifiable(referenciasRelativas),
        fecha = fecha == null ? null : VtpValor.fecha(fecha),
        turno = turno == null ? null : VtpValor.turno(turno),
        posicion = posicion == null ? null : VtpValor.posicion(posicion) {
    for (final entrada in this.referenciasRelativas.entries) {
      if (!_esReferenciaBaseValida(entrada.key) ||
          !_esReferenciaBaseValida(entrada.value)) {
        throw VtpError(
          'Mapa de referencia relativa no válido: '
          '${entrada.key} → ${entrada.value}.',
        );
      }
    }
  }

  static bool _esReferenciaBaseValida(String referencia) =>
      RegExp(r'^[A-G][1-9][0-9]*$').hasMatch(referencia);

  final Map<String, VtpValor> casillas;
  /// Relaciona la coordenada del patrón con la casilla equivalente de la
  /// rejilla coincidente. Se usa una entrada por casilla base (p. ej. A2→D4).
  final Map<String, String> referenciasRelativas;
  final VtpValor? fecha;
  final VtpValor? turno;
  final VtpValor? posicion;

  VtpValor resolverCampo(VtpCampoContexto campo) {
    final valor = switch (campo) {
      VtpCampoContexto.fecha => fecha,
      VtpCampoContexto.turno => turno,
      VtpCampoContexto.posicion => posicion,
    };
    if (valor == null) {
      throw VtpError('El dato de contexto $campo no está disponible en esta aparición.');
    }
    return valor;
  }

  VtpValor resolver(String referencia) {
    if (!RegExp(r'^[A-G][1-9]\d*(?:\.[12])?$').hasMatch(referencia)) {
      throw VtpError('Referencia de casilla no válida: $referencia.');
    }
    final separador = referencia.indexOf('.');
    final base = separador < 0 ? referencia : referencia.substring(0, separador);
    final sufijo = separador < 0 ? '' : referencia.substring(separador);
    final baseCoincidente = referenciasRelativas[base] ?? base;
    final referenciaCoincidente = '$baseCoincidente$sufijo';
    final directa = casillas[referenciaCoincidente];
    if (directa != null) return directa;

    if (separador < 0) {
      throw VtpError(
        'La casilla $referencia (mapeada a $baseCoincidente) '
        'no tiene un valor disponible.',
      );
    }
    final fijo = casillas[baseCoincidente];
    if (fijo == null || fijo.tipo != VtpTipoDato.fijo) {
      throw VtpError('La referencia $base no contiene un fijo de dos dígitos.');
    }
    final digitos = fijo.valor as String;
    final posicion = int.parse(referencia.substring(separador + 1));
    return VtpValor.digito(digitos[posicion - 1]);
  }
}

class VtpInterprete {
  const VtpInterprete();

  VtpValor evaluar(VtpExpresion expresion, VtpContexto contexto) {
    if (expresion is VtpConstante) return expresion.valor;
    if (expresion is VtpReferencia) return contexto.resolver(expresion.referencia);
    if (expresion is VtpReferenciaCampo) return contexto.resolverCampo(expresion.campo);
    if (expresion is VtpLlamada) {
      return _evaluarFuncion(expresion, contexto);
    }
    if (expresion is VtpNegacion) {
      return VtpValor.logico(!evaluar(expresion.expresion, contexto).booleano);
    }
    if (expresion is VtpCondicional) {
      final condicion = evaluar(expresion.condicion, contexto).booleano;
      return evaluar(condicion ? expresion.siVerdadero : expresion.siFalso, contexto);
    }
    if (expresion is VtpBinaria) return _evaluarBinaria(expresion, contexto);
    throw const VtpError('Tipo de bloque o expresión no reconocido.');
  }

  VtpValor _evaluarFuncion(VtpLlamada llamada, VtpContexto contexto) {
    final argumento = evaluar(llamada.argumento, contexto);
    final funcion = llamada.funcion;

    if (funcion == VtpFuncion.decena || funcion == VtpFuncion.terminal) {
      final fijo = _comoFijo(argumento);
      final indice = funcion == VtpFuncion.decena ? 0 : 1;
      return VtpValor.digito(fijo[indice]);
    }
    if (funcion == VtpFuncion.esDigito) {
      final valido = argumento.tipo == VtpTipoDato.digito ||
          (argumento.tipo == VtpTipoDato.entero &&
              (argumento.valor as int) >= 0 &&
              (argumento.valor as int) <= 9);
      return VtpValor.logico(valido);
    }
    if (funcion == VtpFuncion.esPareja) {
      final fijo = _comoFijo(argumento);
      return VtpValor.logico(fijo[0] == fijo[1]);
    }
    if (funcion == VtpFuncion.sumaCifras) {
      final texto = argumento.tipo == VtpTipoDato.fijo
          ? argumento.valor as String
          : _enteroNoNegativo(argumento).toString();
      final suma = texto.split('').fold<int>(
            0,
            (total, digito) => total + int.parse(digito),
          );
      return VtpValor.entero(suma);
    }
    if (funcion == VtpFuncion.esPar || funcion == VtpFuncion.esImpar) {
      final numero = _enteroNoNegativo(argumento);
      final par = numero.isEven;
      return VtpValor.logico(funcion == VtpFuncion.esPar ? par : !par);
    }

    if (argumento.tipo != VtpTipoDato.fecha) {
      throw const VtpError('La función de calendario requiere una fecha.');
    }
    final fecha = argumento.valor as DateTime;
    switch (funcion) {
      case VtpFuncion.diaSemana:
        // Convención del proyecto: domingo=1, lunes=2, ..., sábado=7.
        return VtpValor.entero(fecha.weekday % 7 + 1);
      case VtpFuncion.diaMes:
        return VtpValor.entero(fecha.day);
      case VtpFuncion.mes:
        return VtpValor.entero(fecha.month);
      case VtpFuncion.semanaAnio:
        final primero = DateTime(fecha.year, 1, 1);
        final domingoDelPrimero =
            primero.subtract(Duration(days: primero.weekday % 7));
        final domingo = fecha.subtract(Duration(days: fecha.weekday % 7));
        return VtpValor.entero(
          domingo.difference(domingoDelPrimero).inDays ~/ 7,
        );
      case VtpFuncion.decena:
      case VtpFuncion.terminal:
      case VtpFuncion.esDigito:
      case VtpFuncion.esPareja:
      case VtpFuncion.esPar:
      case VtpFuncion.esImpar:
      case VtpFuncion.sumaCifras:
        throw const VtpError('Función no válida para fechas.');
    }
  }

  String _comoFijo(VtpValor valor) {
    if (valor.tipo == VtpTipoDato.fijo) return valor.valor as String;
    if (valor.tipo == VtpTipoDato.entero) {
      final numero = valor.valor as int;
      if (numero >= 0 && numero <= 99) {
        return numero.toString().padLeft(2, '0');
      }
    }
    throw const VtpError('Esta función requiere un fijo de dos cifras (00-99).');
  }

  int _enteroNoNegativo(VtpValor valor) {
    if (valor.tipo == VtpTipoDato.entero && (valor.valor as int) >= 0) {
      return valor.valor as int;
    }
    if (valor.tipo == VtpTipoDato.digito) {
      return int.parse(valor.valor as String);
    }
    throw const VtpError('Esta función requiere un entero no negativo.');
  }

  VtpValor _evaluarBinaria(VtpBinaria expresion, VtpContexto contexto) {
    final izquierda = evaluar(expresion.izquierda, contexto);
    if (expresion.operador == VtpOperador.y && !izquierda.booleano) {
      return VtpValor.logico(false);
    }
    if (expresion.operador == VtpOperador.o && izquierda.booleano) {
      return VtpValor.logico(true);
    }
    final derecha = evaluar(expresion.derecha, contexto);
    final operador = expresion.operador;

    if (operador == VtpOperador.y || operador == VtpOperador.o) {
      final a = izquierda.booleano;
      final b = derecha.booleano;
      return VtpValor.logico(operador == VtpOperador.y ? a && b : a || b);
    }
    if (operador == VtpOperador.igual || operador == VtpOperador.distinto) {
      final iguales = _iguales(izquierda, derecha);
      return VtpValor.logico(operador == VtpOperador.igual ? iguales : !iguales);
    }
    if (!izquierda.esNumerico || !derecha.esNumerico) {
      throw const VtpError('Esta operación requiere dos valores numéricos.');
    }

    final a = izquierda.numero;
    final b = derecha.numero;
    switch (operador) {
      case VtpOperador.sumar:
        return _resultadoNumerico(a + b, izquierda, derecha);
      case VtpOperador.restar:
        return _resultadoNumerico(a - b, izquierda, derecha);
      case VtpOperador.multiplicar:
        return _resultadoNumerico(a * b, izquierda, derecha);
      case VtpOperador.dividir:
        if (b == 0) throw const VtpError('No se puede dividir entre cero.');
        return VtpValor.decimal(a / b);
      case VtpOperador.modulo:
        if (b == 0) throw const VtpError('No se puede calcular módulo entre cero.');
        return _resultadoNumerico(a % b, izquierda, derecha);
      case VtpOperador.mayor:
        return VtpValor.logico(a > b);
      case VtpOperador.menor:
        return VtpValor.logico(a < b);
      case VtpOperador.mayorIgual:
        return VtpValor.logico(a >= b);
      case VtpOperador.menorIgual:
        return VtpValor.logico(a <= b);
      case VtpOperador.igual:
      case VtpOperador.distinto:
      case VtpOperador.y:
      case VtpOperador.o:
        throw const VtpError('Operador no válido para valores numéricos.');
    }
  }

  bool _iguales(VtpValor a, VtpValor b) {
    if (a.esNumerico && b.esNumerico) return a.numero == b.numero;
    if (a.tipo != b.tipo) return false;
    return a.valor == b.valor;
  }

  VtpValor _resultadoNumerico(num valor, VtpValor a, VtpValor b) {
    if (a.tipo != VtpTipoDato.decimal &&
        b.tipo != VtpTipoDato.decimal &&
        valor == valor.roundToDouble()) {
      return VtpValor.entero(valor.toInt());
    }
    return VtpValor.decimal(valor);
  }
}
).hasMatch(referencia);

  final Map<String, VtpValor> casillas;
  /// Relaciona la coordenada del patrón con la casilla equivalente de la
  /// rejilla coincidente. Se usa una entrada por casilla base (p. ej. A2→D4).
  final Map<String, String> referenciasRelativas;
  final VtpValor? fecha;
  final VtpValor? turno;
  final VtpValor? posicion;

  VtpValor resolverCampo(VtpCampoContexto campo) {
    final valor = switch (campo) {
      VtpCampoContexto.fecha => fecha,
      VtpCampoContexto.turno => turno,
      VtpCampoContexto.posicion => posicion,
    };
    if (valor == null) {
      throw VtpError('El dato de contexto $campo no está disponible en esta aparición.');
    }
    return valor;
  }

  VtpValor resolver(String referencia) {
    if (!RegExp(r'^[A-G][1-9]\d*(?:\.[12])?$').hasMatch(referencia)) {
      throw VtpError('Referencia de casilla no válida: $referencia.');
    }
    final directa = casillas[referencia];
    if (directa != null) return directa;

    final separador = referencia.indexOf('.');
    if (separador < 0) {
      throw VtpError('La casilla $referencia no tiene un valor disponible.');
    }
    final base = referencia.substring(0, separador);
    final fijo = casillas[base];
    if (fijo == null || fijo.tipo != VtpTipoDato.fijo) {
      throw VtpError('La referencia $base no contiene un fijo de dos dígitos.');
    }
    final digitos = fijo.valor as String;
    final posicion = int.parse(referencia.substring(separador + 1));
    return VtpValor.digito(digitos[posicion - 1]);
  }
}

class VtpInterprete {
  const VtpInterprete();

  VtpValor evaluar(VtpExpresion expresion, VtpContexto contexto) {
    if (expresion is VtpConstante) return expresion.valor;
    if (expresion is VtpReferencia) return contexto.resolver(expresion.referencia);
    if (expresion is VtpReferenciaCampo) return contexto.resolverCampo(expresion.campo);
    if (expresion is VtpLlamada) {
      return _evaluarFuncion(expresion, contexto);
    }
    if (expresion is VtpNegacion) {
      return VtpValor.logico(!evaluar(expresion.expresion, contexto).booleano);
    }
    if (expresion is VtpCondicional) {
      final condicion = evaluar(expresion.condicion, contexto).booleano;
      return evaluar(condicion ? expresion.siVerdadero : expresion.siFalso, contexto);
    }
    if (expresion is VtpBinaria) return _evaluarBinaria(expresion, contexto);
    throw const VtpError('Tipo de bloque o expresión no reconocido.');
  }

  VtpValor _evaluarFuncion(VtpLlamada llamada, VtpContexto contexto) {
    final argumento = evaluar(llamada.argumento, contexto);
    final funcion = llamada.funcion;

    if (funcion == VtpFuncion.decena || funcion == VtpFuncion.terminal) {
      final fijo = _comoFijo(argumento);
      final indice = funcion == VtpFuncion.decena ? 0 : 1;
      return VtpValor.digito(fijo[indice]);
    }
    if (funcion == VtpFuncion.esDigito) {
      final valido = argumento.tipo == VtpTipoDato.digito ||
          (argumento.tipo == VtpTipoDato.entero &&
              (argumento.valor as int) >= 0 &&
              (argumento.valor as int) <= 9);
      return VtpValor.logico(valido);
    }
    if (funcion == VtpFuncion.esPareja) {
      final fijo = _comoFijo(argumento);
      return VtpValor.logico(fijo[0] == fijo[1]);
    }
    if (funcion == VtpFuncion.sumaCifras) {
      final texto = argumento.tipo == VtpTipoDato.fijo
          ? argumento.valor as String
          : _enteroNoNegativo(argumento).toString();
      final suma = texto.split('').fold<int>(
            0,
            (total, digito) => total + int.parse(digito),
          );
      return VtpValor.entero(suma);
    }
    if (funcion == VtpFuncion.esPar || funcion == VtpFuncion.esImpar) {
      final numero = _enteroNoNegativo(argumento);
      final par = numero.isEven;
      return VtpValor.logico(funcion == VtpFuncion.esPar ? par : !par);
    }

    if (argumento.tipo != VtpTipoDato.fecha) {
      throw const VtpError('La función de calendario requiere una fecha.');
    }
    final fecha = argumento.valor as DateTime;
    switch (funcion) {
      case VtpFuncion.diaSemana:
        // Convención del proyecto: domingo=1, lunes=2, ..., sábado=7.
        return VtpValor.entero(fecha.weekday % 7 + 1);
      case VtpFuncion.diaMes:
        return VtpValor.entero(fecha.day);
      case VtpFuncion.mes:
        return VtpValor.entero(fecha.month);
      case VtpFuncion.semanaAnio:
        final primero = DateTime(fecha.year, 1, 1);
        final domingoDelPrimero =
            primero.subtract(Duration(days: primero.weekday % 7));
        final domingo = fecha.subtract(Duration(days: fecha.weekday % 7));
        return VtpValor.entero(
          domingo.difference(domingoDelPrimero).inDays ~/ 7,
        );
      case VtpFuncion.decena:
      case VtpFuncion.terminal:
      case VtpFuncion.esDigito:
      case VtpFuncion.esPareja:
      case VtpFuncion.esPar:
      case VtpFuncion.esImpar:
      case VtpFuncion.sumaCifras:
        throw const VtpError('Función no válida para fechas.');
    }
  }

  String _comoFijo(VtpValor valor) {
    if (valor.tipo == VtpTipoDato.fijo) return valor.valor as String;
    if (valor.tipo == VtpTipoDato.entero) {
      final numero = valor.valor as int;
      if (numero >= 0 && numero <= 99) {
        return numero.toString().padLeft(2, '0');
      }
    }
    throw const VtpError('Esta función requiere un fijo de dos cifras (00-99).');
  }

  int _enteroNoNegativo(VtpValor valor) {
    if (valor.tipo == VtpTipoDato.entero && (valor.valor as int) >= 0) {
      return valor.valor as int;
    }
    if (valor.tipo == VtpTipoDato.digito) {
      return int.parse(valor.valor as String);
    }
    throw const VtpError('Esta función requiere un entero no negativo.');
  }

  VtpValor _evaluarBinaria(VtpBinaria expresion, VtpContexto contexto) {
    final izquierda = evaluar(expresion.izquierda, contexto);
    if (expresion.operador == VtpOperador.y && !izquierda.booleano) {
      return VtpValor.logico(false);
    }
    if (expresion.operador == VtpOperador.o && izquierda.booleano) {
      return VtpValor.logico(true);
    }
    final derecha = evaluar(expresion.derecha, contexto);
    final operador = expresion.operador;

    if (operador == VtpOperador.y || operador == VtpOperador.o) {
      final a = izquierda.booleano;
      final b = derecha.booleano;
      return VtpValor.logico(operador == VtpOperador.y ? a && b : a || b);
    }
    if (operador == VtpOperador.igual || operador == VtpOperador.distinto) {
      final iguales = _iguales(izquierda, derecha);
      return VtpValor.logico(operador == VtpOperador.igual ? iguales : !iguales);
    }
    if (!izquierda.esNumerico || !derecha.esNumerico) {
      throw const VtpError('Esta operación requiere dos valores numéricos.');
    }

    final a = izquierda.numero;
    final b = derecha.numero;
    switch (operador) {
      case VtpOperador.sumar:
        return _resultadoNumerico(a + b, izquierda, derecha);
      case VtpOperador.restar:
        return _resultadoNumerico(a - b, izquierda, derecha);
      case VtpOperador.multiplicar:
        return _resultadoNumerico(a * b, izquierda, derecha);
      case VtpOperador.dividir:
        if (b == 0) throw const VtpError('No se puede dividir entre cero.');
        return VtpValor.decimal(a / b);
      case VtpOperador.modulo:
        if (b == 0) throw const VtpError('No se puede calcular módulo entre cero.');
        return _resultadoNumerico(a % b, izquierda, derecha);
      case VtpOperador.mayor:
        return VtpValor.logico(a > b);
      case VtpOperador.menor:
        return VtpValor.logico(a < b);
      case VtpOperador.mayorIgual:
        return VtpValor.logico(a >= b);
      case VtpOperador.menorIgual:
        return VtpValor.logico(a <= b);
      case VtpOperador.igual:
      case VtpOperador.distinto:
      case VtpOperador.y:
      case VtpOperador.o:
        throw const VtpError('Operador no válido para valores numéricos.');
    }
  }

  bool _iguales(VtpValor a, VtpValor b) {
    if (a.esNumerico && b.esNumerico) return a.numero == b.numero;
    if (a.tipo != b.tipo) return false;
    return a.valor == b.valor;
  }

  VtpValor _resultadoNumerico(num valor, VtpValor a, VtpValor b) {
    if (a.tipo != VtpTipoDato.decimal &&
        b.tipo != VtpTipoDato.decimal &&
        valor == valor.roundToDouble()) {
      return VtpValor.entero(valor.toInt());
    }
    return VtpValor.decimal(valor);
  }
}
