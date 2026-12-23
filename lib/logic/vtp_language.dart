/// Núcleo del lenguaje VTP (VTablas Programming).
///
/// Esta primera versión define un AST tipado y un intérprete seguro. No genera
/// código Dart ni ejecuta expresiones arbitrarias.
library;

enum VtpTipoDato { entero, decimal, digito, fijo, logico, fecha, turno, posicion, lista }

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

  factory VtpValor.lista(Iterable<VtpValor> valores) =>
      VtpValor._(VtpTipoDato.lista, List<VtpValor>.unmodifiable(valores));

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

  /// Un fijo también es numérico: las fórmulas comparan y suman los fijos
  /// de las casillas (p. ej. «c1 + c3 = c5») sin perder los ceros iniciales
  /// al mostrarse.
  bool get esNumerico =>
      tipo == VtpTipoDato.entero ||
      tipo == VtpTipoDato.decimal ||
      tipo == VtpTipoDato.digito ||
      tipo == VtpTipoDato.fijo;

  num get numero {
    if (!esNumerico) throw VtpError('Se esperaba un número y se recibió $tipo.');
    return switch (tipo) {
      VtpTipoDato.entero => valor as int,
      VtpTipoDato.decimal => valor as double,
      VtpTipoDato.digito => int.parse(valor as String),
      VtpTipoDato.fijo => int.parse(valor as String),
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
  decena, terminal, inverso, esDigito, esPareja, esPar, esImpar, sumaCifras,
  diaSemana, diaMes, mes, semanaAnio, contarVerdaderos,
}

/// Llamada a una función integrada y tipada de VTP.
class VtpLlamada extends VtpExpresion {
  const VtpLlamada(this.funcion, this.argumento);
  final VtpFuncion funcion;
  final VtpExpresion argumento;
}

class VtpRepetir extends VtpExpresion {
  const VtpRepetir({required this.veces, required this.expresion});
  final int veces;
  final VtpExpresion expresion;
}

/// Referencia a una variable declarada en la sección Declaraciones.
///
/// La declaración corre antes de la condición y deja el valor de la
/// variable en el contexto; leerla antes de declararla es un error.
class VtpReferenciaVariable extends VtpExpresion {
  const VtpReferenciaVariable(this.nombre);
  final String nombre;
}

class VtpIndiceRepeticion extends VtpExpresion {
  const VtpIndiceRepeticion();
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
    Map<String, VtpValor> variables = const {},
    String? estado,
    DateTime? fecha,
    String? turno,
    int? posicion,
    int? indiceRepeticion,
  })  : casillas = Map<String, VtpValor>.unmodifiable(casillas),
        referenciasRelativas =
            Map<String, String>.unmodifiable(referenciasRelativas),
        variables = Map<String, VtpValor>.unmodifiable(variables),
        estado = estado?.trim().toUpperCase(),
        fecha = fecha == null ? null : VtpValor.fecha(fecha),
        turno = turno == null ? null : VtpValor.turno(turno),
        posicion = posicion == null ? null : VtpValor.posicion(posicion),
        indiceRepeticion = indiceRepeticion == null ? null : VtpValor.entero(indiceRepeticion) {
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

  /// Valores que dejaron las declaraciones de la fórmula en esta aparición.
  final Map<String, VtpValor> variables;
  final String? estado;
  final VtpValor? fecha;
  final VtpValor? turno;
  final VtpValor? posicion;
  final VtpValor? indiceRepeticion;

  VtpContexto conIndiceRepeticion(int indice) => VtpContexto(
        casillas: casillas,
        referenciasRelativas: referenciasRelativas,
        variables: variables,
        estado: estado,
        fecha: fecha?.valor as DateTime?,
        turno: turno?.valor as String?,
        posicion: posicion?.valor as int?,
        indiceRepeticion: indice,
      );

  /// Copia del contexto con otras variables: la usan las declaraciones para
  /// acumular sus valores sin tocar el original.
  VtpContexto conVariables(Map<String, VtpValor> nuevas) => VtpContexto(
        casillas: casillas,
        referenciasRelativas: referenciasRelativas,
        variables: nuevas,
        estado: estado,
        fecha: fecha?.valor as DateTime?,
        turno: turno?.valor as String?,
        posicion: posicion?.valor as int?,
        indiceRepeticion: indiceRepeticion?.valor as int?,
      );

  VtpValor resolverVariable(String nombre) {
    final normalizado = nombre.trim();
    if (normalizado.isEmpty) {
      throw const VtpError('El nombre de la variable está vacío.');
    }
    final valor = variables[normalizado];
    if (valor == null) {
      throw VtpError('La variable «$normalizado» no está declarada.');
    }
    return valor;
  }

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
    if (expresion is VtpReferencia) {
      return contexto.resolver(expresion.referencia);
    }
    if (expresion is VtpReferenciaVariable) {
      return contexto.resolverVariable(expresion.nombre);
    }
    if (expresion is VtpReferenciaCampo) {
      return contexto.resolverCampo(expresion.campo);
    }
    if (expresion is VtpIndiceRepeticion) {
      final indice = contexto.indiceRepeticion;
      if (indice == null) throw const VtpError('El índice solo existe dentro de repetir.');
      return indice;
    }
    if (expresion is VtpRepetir) {
      if (expresion.veces < 0 || expresion.veces > 1000) throw const VtpError('Repetir admite entre 0 y 1000 iteraciones.');
      return VtpValor.lista(List.generate(expresion.veces, (i) => evaluar(expresion.expresion, contexto.conIndiceRepeticion(i + 1)), growable: false));
    }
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
    if (funcion == VtpFuncion.contarVerdaderos) {
      if (argumento.tipo != VtpTipoDato.lista) throw const VtpError('Contar verdaderos requiere una lista lógica.');
      final valores = argumento.valor as List<VtpValor>;
      if (valores.any((v) => v.tipo != VtpTipoDato.logico)) throw const VtpError('La lista debe contener únicamente valores lógicos.');
      return VtpValor.entero(valores.where((v) => v.booleano).length);
    }

    if (funcion == VtpFuncion.decena || funcion == VtpFuncion.terminal) {
      final fijo = _comoFijo(argumento);
      final indice = funcion == VtpFuncion.decena ? 0 : 1;
      return VtpValor.digito(fijo[indice]);
    }
    if (funcion == VtpFuncion.inverso) {
      // El inverso del fijo: 34 → 43 y 05 → 50. Las cifras se voltean.
      final fijo = _comoFijo(argumento);
      return VtpValor.fijo(String.fromCharCodes(fijo.codeUnits.reversed));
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
      case VtpFuncion.inverso:
      case VtpFuncion.esDigito:
      case VtpFuncion.esPareja:
      case VtpFuncion.esPar:
      case VtpFuncion.esImpar:
      case VtpFuncion.sumaCifras:
      case VtpFuncion.contarVerdaderos:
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
