import 'vtp_blocks.dart';
import 'vtp_language.dart';

/// Modelo de edición del laboratorio de fórmulas (formato 2).
///
/// El documento es un árbol tipado: cada hueco (enchufe) solo admite
/// expresiones y la estructura dibujada ES la fórmula. Se compila a
/// [VtpBloqueVisual] con un recorrido directo, sin analizador de texto ni
/// precedencia implícita. Las fórmulas guardadas por el editor anterior
/// (lista plana de bloques infijos) se convierten con [VtpDocumentoFormula.desdeLegado].

/// Límites del documento, compartidos con el repositorio y los tests.
const int kVtpNodosMaximo = 1000;
const int kVtpProfundidadMaxima = 64;
const int kVtpFilasRejillaMaximo = 20;

final RegExp _referenciaValida = RegExp(r'^[A-G][1-9]\d*(?:\.[12])?$');

/// Familia de un operador: decide el color del bloque en la mesa.
enum VtpFamiliaOperador { aritmetica, comparacion, logica }

extension VtpSimbolosOperador on VtpOperador {
  String get simbolo => switch (this) {
    VtpOperador.sumar => '+',
    VtpOperador.restar => '−',
    VtpOperador.multiplicar => '×',
    VtpOperador.dividir => '÷',
    VtpOperador.modulo => '%',
    VtpOperador.mayor => '>',
    VtpOperador.menor => '<',
    VtpOperador.mayorIgual => '≥',
    VtpOperador.menorIgual => '≤',
    VtpOperador.igual => '=',
    VtpOperador.distinto => '≠',
    VtpOperador.y => 'y',
    VtpOperador.o => 'o',
  };

  VtpFamiliaOperador get familia => switch (this) {
    VtpOperador.sumar ||
    VtpOperador.restar ||
    VtpOperador.multiplicar ||
    VtpOperador.dividir ||
    VtpOperador.modulo => VtpFamiliaOperador.aritmetica,
    VtpOperador.mayor ||
    VtpOperador.menor ||
    VtpOperador.mayorIgual ||
    VtpOperador.menorIgual ||
    VtpOperador.igual ||
    VtpOperador.distinto => VtpFamiliaOperador.comparacion,
    VtpOperador.y || VtpOperador.o => VtpFamiliaOperador.logica,
  };
}

extension VtpEtiquetasFuncion on VtpFuncion {
  String get etiqueta => switch (this) {
    VtpFuncion.decena => 'decena',
    VtpFuncion.terminal => 'terminal',
    VtpFuncion.inverso => 'inverso',
    VtpFuncion.esDigito => 'es dígito',
    VtpFuncion.esPareja => 'es pareja',
    VtpFuncion.esPar => 'es par',
    VtpFuncion.esImpar => 'es impar',
    VtpFuncion.sumaCifras => 'suma cifras',
    VtpFuncion.diaSemana => 'día semana',
    VtpFuncion.diaMes => 'día mes',
    VtpFuncion.mes => 'mes',
    VtpFuncion.semanaAnio => 'semana año',
    VtpFuncion.contarVerdaderos => 'contar verdaderos',
  };

  String get descripcion => switch (this) {
    VtpFuncion.decena => 'primer dígito del fijo',
    VtpFuncion.terminal => 'segundo dígito del fijo',
    VtpFuncion.inverso => 'el fijo al revés (34 → 43)',
    VtpFuncion.esDigito => '¿el valor es un dígito?',
    VtpFuncion.esPareja => '¿los dos dígitos del fijo son iguales?',
    VtpFuncion.esPar => '¿el número es par?',
    VtpFuncion.esImpar => '¿el número es impar?',
    VtpFuncion.sumaCifras => 'suma de los dígitos del valor',
    VtpFuncion.diaSemana => '1 domingo … 7 sábado',
    VtpFuncion.diaMes => 'día del mes de la fecha',
    VtpFuncion.mes => 'mes de la fecha (1–12)',
    VtpFuncion.semanaAnio => 'semana del año desde el primer domingo',
    VtpFuncion.contarVerdaderos => 'cuántos verdaderos hay en una lista',
  };
}

extension VtpEtiquetasCampo on VtpCampoContexto {
  String get etiqueta => switch (this) {
    VtpCampoContexto.fecha => 'fecha',
    VtpCampoContexto.turno => 'turno',
    VtpCampoContexto.posicion => 'posición',
  };
}

/// Niveles del análisis estático del documento.
class VtpHallazgo {
  const VtpHallazgo.error(this.mensaje) : esError = true;
  const VtpHallazgo.aviso(this.mensaje) : esError = false;

  final bool esError;
  final String mensaje;
}

/// Nodo de expresión del editor. Los hijos se guardan en campos mutables
/// porque la mesa de trabajo edita el árbol en sitio.
sealed class VtpNodoFormula {
  VtpNodoFormula(this.id);

  final String id;

  /// Hijos con contenido, en orden. No incluye los huecos vacíos.
  Iterable<VtpNodoFormula> get hijos;

  /// Pone en `null` el enchufe que contiene a [hijo] (si es directo).
  void anularHijo(VtpNodoFormula hijo);

  /// Etiqueta corta para mensajes del análisis («A2 + …», «decena»).
  String get resumen;
}

class VtpNodoNumero extends VtpNodoFormula {
  VtpNodoNumero(super.id, this.valor);

  num valor;

  @override
  Iterable<VtpNodoFormula> get hijos => const <VtpNodoFormula>[];

  @override
  void anularHijo(VtpNodoFormula hijo) {}

  @override
  String get resumen => valor.toString();
}

class VtpNodoReferencia extends VtpNodoFormula {
  VtpNodoReferencia(super.id, this.referencia);

  String referencia;

  @override
  Iterable<VtpNodoFormula> get hijos => const <VtpNodoFormula>[];

  @override
  void anularHijo(VtpNodoFormula hijo) {}

  @override
  String get resumen => referencia;
}

/// Lectura de una variable declarada en la sección Declaraciones.
class VtpNodoVariable extends VtpNodoFormula {
  VtpNodoVariable(super.id, this.nombre);

  String nombre;

  @override
  Iterable<VtpNodoFormula> get hijos => const <VtpNodoFormula>[];

  @override
  void anularHijo(VtpNodoFormula hijo) {}

  @override
  String get resumen => nombre;
}

class VtpNodoCampo extends VtpNodoFormula {
  VtpNodoCampo(super.id, this.campo);

  VtpCampoContexto campo;

  @override
  Iterable<VtpNodoFormula> get hijos => const <VtpNodoFormula>[];

  @override
  void anularHijo(VtpNodoFormula hijo) {}

  @override
  String get resumen => campo.etiqueta;
}

class VtpNodoIndice extends VtpNodoFormula {
  VtpNodoIndice(super.id);

  @override
  Iterable<VtpNodoFormula> get hijos => const <VtpNodoFormula>[];

  @override
  void anularHijo(VtpNodoFormula hijo) {}

  @override
  String get resumen => 'índice';
}

class VtpNodoOperador extends VtpNodoFormula {
  VtpNodoOperador(
    super.id, {
    required this.operador,
    this.izquierda,
    this.derecha,
  });

  VtpOperador operador;
  VtpNodoFormula? izquierda;
  VtpNodoFormula? derecha;

  @override
  Iterable<VtpNodoFormula> get hijos => <VtpNodoFormula>[
    if (izquierda != null) izquierda!,
    if (derecha != null) derecha!,
  ];

  @override
  void anularHijo(VtpNodoFormula hijo) {
    if (izquierda == hijo) {
      izquierda = null;
    } else if (derecha == hijo) {
      derecha = null;
    }
  }

  @override
  String get resumen => operador.simbolo;
}

class VtpNodoNegacion extends VtpNodoFormula {
  VtpNodoNegacion(super.id, this.expresion);

  VtpNodoFormula? expresion;

  @override
  Iterable<VtpNodoFormula> get hijos => <VtpNodoFormula>[
    if (expresion != null) expresion!,
  ];

  @override
  void anularHijo(VtpNodoFormula hijo) {
    if (expresion == hijo) expresion = null;
  }

  @override
  String get resumen => 'no';
}

class VtpNodoFuncion extends VtpNodoFormula {
  VtpNodoFuncion(super.id, this.funcion, this.argumento);

  VtpFuncion funcion;
  VtpNodoFormula? argumento;

  @override
  Iterable<VtpNodoFormula> get hijos => <VtpNodoFormula>[
    if (argumento != null) argumento!,
  ];

  @override
  void anularHijo(VtpNodoFormula hijo) {
    if (argumento == hijo) argumento = null;
  }

  @override
  String get resumen => funcion.etiqueta;
}

class VtpNodoSi extends VtpNodoFormula {
  VtpNodoSi(super.id, {this.condicion, this.entonces, this.siNo});

  VtpNodoFormula? condicion;
  VtpNodoFormula? entonces;
  VtpNodoFormula? siNo;

  @override
  Iterable<VtpNodoFormula> get hijos => <VtpNodoFormula>[
    if (condicion != null) condicion!,
    if (entonces != null) entonces!,
    if (siNo != null) siNo!,
  ];

  @override
  void anularHijo(VtpNodoFormula hijo) {
    if (condicion == hijo) {
      condicion = null;
    } else if (entonces == hijo) {
      entonces = null;
    } else if (siNo == hijo) {
      siNo = null;
    }
  }

  @override
  String get resumen => 'si';
}

class VtpNodoRepetir extends VtpNodoFormula {
  VtpNodoRepetir(super.id, {required this.veces, this.cuerpo});

  int veces;
  VtpNodoFormula? cuerpo;

  @override
  Iterable<VtpNodoFormula> get hijos => <VtpNodoFormula>[
    if (cuerpo != null) cuerpo!,
  ];

  @override
  void anularHijo(VtpNodoFormula hijo) {
    if (cuerpo == hijo) cuerpo = null;
  }

  @override
  String get resumen => 'repetir $veces veces';
}

/// Acciones que se ejecutan cuando el filtro acepta una aparición.
sealed class VtpAccionFormula {
  VtpAccionFormula(this.id);

  final String id;

  String get resumen;
}

class VtpAccionMarcarFormula extends VtpAccionFormula {
  VtpAccionMarcarFormula(super.id, this.referencia);

  String referencia;

  @override
  String get resumen => 'marcar $referencia';
}

class VtpAccionCalcularFormula extends VtpAccionFormula {
  VtpAccionCalcularFormula(super.id, this.clave, this.expresion);

  String clave;
  VtpNodoFormula? expresion;

  @override
  String get resumen => 'calcular $clave';
}

/// Declaración: define una variable con un nombre y una expresión. Corre
/// antes que las condiciones, de arriba abajo, en cada aparición; las filas
/// y las acciones pueden leer las variables ya declaradas.
class VtpDeclaracionFormula {
  VtpDeclaracionFormula(this.id, this.nombre, this.expresion);

  final String id;
  String nombre;
  VtpNodoFormula? expresion;

  String get resumen => 'definir $nombre';
}

/// Fórmula compilada y lista para el motor VTP.
class VtpFormulaCompilada {
  const VtpFormulaCompilada({
    this.declaraciones = const <VtpBloqueDeclaracion>[],
    required this.condicion,
    required this.acciones,
  });

  final List<VtpBloqueDeclaracion> declaraciones;
  final VtpBloqueVisual condicion;
  final List<VtpBloqueAccion> acciones;
}

/// Documento completo del laboratorio: declaraciones de variables, filas de
/// condiciones del filtro, acciones, bandeja de borradores y estado de la
/// rejilla de referencia.
class VtpDocumentoFormula {
  VtpDocumentoFormula() : _contador = 0;

  /// Filas de condiciones: se combinan con los conectores (y/o) para formar
  /// la condición del filtro. La primera fila es la principal.
  final List<VtpNodoFormula> condiciones = <VtpNodoFormula>[];

  /// Conector entre filas: `conectores[i]` une la fila `i` con la `i + 1`.
  /// Solo admite `y` y `o`; su largo es `condiciones.length - 1`.
  final List<VtpOperador> conectores = <VtpOperador>[];

  /// Variables que se calculan antes de las condiciones.
  final List<VtpDeclaracionFormula> declaraciones = <VtpDeclaracionFormula>[];

  final List<VtpAccionFormula> acciones = <VtpAccionFormula>[];
  final List<VtpNodoFormula> borradores = <VtpNodoFormula>[];

  int filasRejilla = 2;
  final Set<String> seleccionRejilla = <String>{};

  int _contador;

  /// Identidad nueva y única dentro del documento.
  String crearId() => 'n${_contador++}';

  /// Compatibilidad con el editor de una sola condición: la primera fila
  /// cuando hay una; con varias, el árbol combinado con los conectores.
  VtpNodoFormula? get condicion {
    if (condiciones.isEmpty) return null;
    if (condiciones.length == 1) return condiciones.first;
    return arbolCondiciones();
  }

  set condicion(VtpNodoFormula? nodo) {
    condiciones.clear();
    conectores.clear();
    if (nodo != null) condiciones.add(nodo);
  }

  bool get estaVacio =>
      condiciones.isEmpty &&
      declaraciones.isEmpty &&
      acciones.isEmpty &&
      borradores.isEmpty;

  // --- operaciones de edición ------------------------------------------------

  /// Busca un nodo por identidad en todo el documento.
  VtpNodoFormula? buscarNodo(String idBuscado) {
    final enArboles = <VtpNodoFormula?>[
      ...condiciones,
      for (final declaracion in declaraciones) declaracion.expresion,
      for (final accion in acciones)
        if (accion is VtpAccionCalcularFormula) accion.expresion,
      ...borradores,
    ];
    for (final arbol in enArboles) {
      final hallado = vtpBuscarNodo(arbol, idBuscado);
      if (hallado != null) return hallado;
    }
    return null;
  }

  /// Saca un nodo del árbol en el que esté (sin borrarlo) y lo devuelve.
  ///
  /// Se usa al arrastrar un bloque existente hacia otro enchufe.
  VtpNodoFormula? extraerPorId(String idBuscado) {
    for (var i = 0; i < condiciones.length; i++) {
      if (condiciones[i].id == idBuscado) {
        final nodo = condiciones.removeAt(i);
        if (conectores.isNotEmpty) {
          conectores.removeAt(i > 0 ? i - 1 : 0);
        }
        return nodo;
      }
    }
    for (var i = 0; i < declaraciones.length; i++) {
      if (declaraciones[i].expresion?.id == idBuscado) {
        final nodo = declaraciones[i].expresion;
        declaraciones[i].expresion = null;
        return nodo;
      }
    }
    for (final accion in acciones) {
      if (accion is VtpAccionCalcularFormula &&
          accion.expresion?.id == idBuscado) {
        final nodo = accion.expresion;
        accion.expresion = null;
        return nodo;
      }
    }
    for (var i = 0; i < borradores.length; i++) {
      if (borradores[i].id == idBuscado) {
        return borradores.removeAt(i);
      }
    }
    for (final fila in condiciones) {
      final extraido = fila.extraerDescendiente(idBuscado);
      if (extraido != null) return extraido;
    }
    final extraido = _extraerDescendienteDeclaraciones(idBuscado) ??
        _extraerDescendienteAcciones(idBuscado) ??
        _extraerDescendienteBorradores(idBuscado);
    return extraido;
  }

  VtpNodoFormula? _extraerDescendienteDeclaraciones(String idBuscado) {
    for (final declaracion in declaraciones) {
      final extraido = declaracion.expresion?.extraerDescendiente(idBuscado);
      if (extraido != null) return extraido;
    }
    return null;
  }

  VtpNodoFormula? _extraerDescendienteAcciones(String idBuscado) {
    for (final accion in acciones) {
      if (accion is VtpAccionCalcularFormula) {
        final extraido = accion.expresion?.extraerDescendiente(idBuscado);
        if (extraido != null) return extraido;
      }
    }
    return null;
  }

  VtpNodoFormula? _extraerDescendienteBorradores(String idBuscado) {
    for (final arbol in borradores) {
      final extraido = arbol.extraerDescendiente(idBuscado);
      if (extraido != null) return extraido;
    }
    return null;
  }

  /// Saca una acción de la lista y la devuelve.
  VtpAccionFormula? extraerAccion(String idBuscado) {
    for (var i = 0; i < acciones.length; i++) {
      if (acciones[i].id == idBuscado) {
        return acciones.removeAt(i);
      }
    }
    return null;
  }

  /// Saca una declaración de la lista y la devuelve.
  VtpDeclaracionFormula? extraerDeclaracion(String idBuscado) {
    for (var i = 0; i < declaraciones.length; i++) {
      if (declaraciones[i].id == idBuscado) {
        return declaraciones.removeAt(i);
      }
    }
    return null;
  }

  /// Cantidad total de nodos vivos (filas, declaraciones, acciones y bandeja).
  int get cantidadNodos {
    var total = 0;
    for (final fila in condiciones) {
      total += vtpContarNodos(fila);
    }
    for (final declaracion in declaraciones) {
      total += 1 + vtpContarNodos(declaracion.expresion);
    }
    for (final accion in acciones) {
      if (accion is VtpAccionCalcularFormula) {
        total += vtpContarNodos(accion.expresion);
      }
    }
    total += borradores.fold<int>(
      0,
      (suma, nodo) => suma + vtpContarNodos(nodo),
    );
    return total;
  }

  /// Casillas que la fórmula usa, en orden de aparición: declaraciones,
  /// filas y acciones. Es el patrón que el buscador dibuja en el histórico;
  /// la primera es el ancla del dibujo.
  List<String> celdasUsadas() {
    final salida = <String>[];
    final vistas = <String>{};
    void recolectar(VtpNodoFormula? raiz) {
      if (raiz == null) return;
      if (raiz is VtpNodoReferencia) {
        final separador = raiz.referencia.indexOf('.');
        final base = separador < 0
            ? raiz.referencia
            : raiz.referencia.substring(0, separador);
        if (_referenciaValida.hasMatch(base) && vistas.add(base)) {
          salida.add(base);
        }
      }
      for (final hijo in raiz.hijos) {
        recolectar(hijo);
      }
    }

    for (final declaracion in declaraciones) {
      recolectar(declaracion.expresion);
    }
    for (final fila in condiciones) {
      recolectar(fila);
    }
    for (final accion in acciones) {
      if (accion is VtpAccionMarcarFormula) {
        final separador = accion.referencia.indexOf('.');
        final base = separador < 0
            ? accion.referencia
            : accion.referencia.substring(0, separador);
        if (_referenciaValida.hasMatch(base) && vistas.add(base)) {
          salida.add(base);
        }
      } else if (accion is VtpAccionCalcularFormula) {
        recolectar(accion.expresion);
      }
    }
    return salida;
  }

  /// Arbol único de la condición: las filas unidas por sus conectores.
  /// Los operadores de unión son nodos sintéticos que no se guardan.
  VtpNodoFormula arbolCondiciones() {
    var acumulado = condiciones.first;
    for (var i = 1; i < condiciones.length; i++) {
      acumulado = VtpNodoOperador(
        'c$i',
        operador: conectores[i - 1],
        izquierda: acumulado,
        derecha: condiciones[i],
      );
    }
    return acumulado;
  }

  // --- resumen legible ------------------------------------------------------

  /// Las declaraciones en una línea: `x = A1 + C1`.
  String get resumenDeclaraciones {
    final partes = <String>[
      for (final declaracion in declaraciones)
        '${declaracion.nombre} = ${vtpTextoFormula(declaracion.expresion)}',
    ];
    return partes.join(' · ');
  }

  /// Las condiciones en una línea, unidas por sus conectores.
  String get resumen {
    if (condiciones.isEmpty) return '';
    var texto = vtpTextoFormula(condiciones.first);
    for (var i = 1; i < condiciones.length; i++) {
      texto += ' ${conectores[i - 1].simbolo} ${vtpTextoFormula(condiciones[i])}';
    }
    return texto;
  }

  // --- análisis estático -----------------------------------------------------

  /// Revisa el documento sin ejecutarlo: condición presente, huecos sin
  /// llenar, referencias válidas, índice fuera de un Repetir, variables sin
  /// declarar, etc.
  List<VtpHallazgo> analizar() {
    final hallazgos = <VtpHallazgo>[];
    if (condiciones.isEmpty) {
      hallazgos.add(
        const VtpHallazgo.error(
          'Falta la condición del filtro: arrastra una comparación o una lógica '
          'al enchufe grande de la mesa.',
        ),
      );
    }

    final variablesDeclaradas = <String>{};
    for (final declaracion in declaraciones) {
      final nombre = declaracion.nombre.trim();
      if (nombre.isEmpty) {
        hallazgos.add(
          const VtpHallazgo.error(
            'Una declaración necesita un nombre de variable.',
          ),
        );
      } else if (nombre.length > 30) {
        hallazgos.add(
          VtpHallazgo.error(
            'El nombre «$nombre» supera los 30 caracteres.',
          ),
        );
      } else if (!variablesDeclaradas.add(nombre)) {
        hallazgos.add(
          VtpHallazgo.error(
            'La variable «$nombre» se declara dos veces.',
          ),
        );
      }
      if (declaracion.expresion == null) {
        hallazgos.add(
          VtpHallazgo.error(
            'La declaración «${declaracion.nombre}» tiene la expresión vacía.',
          ),
        );
      } else {
        _revisarNodo(
          declaracion.expresion!,
          hallazgos,
          dentroDeRepetir: false,
          variables: variablesDeclaradas,
        );
      }
    }

    for (var i = 0; i < condiciones.length; i++) {
      final fila = condiciones[i];
      _revisarNodo(
        fila,
        hallazgos,
        dentroDeRepetir: false,
        variables: variablesDeclaradas,
      );
      if (fila is VtpNodoOperador &&
          fila.operador.familia == VtpFamiliaOperador.aritmetica) {
        hallazgos.add(
          VtpHallazgo.aviso(
            'La condición ${i + 1} es solo aritmética: para aceptar o rechazar '
            'tiene que terminar en una comparación o una lógica.',
          ),
        );
      }
    }

    final claves = <String>{};
    for (final accion in acciones) {
      if (accion is VtpAccionMarcarFormula) {
        if (!_referenciaValida.hasMatch(accion.referencia)) {
          hallazgos.add(
            VtpHallazgo.error(
              'La referencia «${accion.referencia}» del bloque Marcar no es '
              'válida (forma A1…G99).',
            ),
          );
        }
      } else if (accion is VtpAccionCalcularFormula) {
        final clave = accion.clave.trim();
        if (clave.isEmpty) {
          hallazgos.add(
            const VtpHallazgo.error(
              'El bloque Calcular necesita una clave con nombre.',
            ),
          );
        } else if (!claves.add(clave)) {
          hallazgos.add(
            VtpHallazgo.error(
              'Hay dos acciones Calcular con la clave «$clave».',
            ),
          );
        }
        if (accion.expresion == null) {
          hallazgos.add(
            VtpHallazgo.error(
              'El bloque Calcular «${accion.clave}» tiene la expresión vacía.',
            ),
          );
        } else {
          _revisarNodo(
            accion.expresion!,
            hallazgos,
            dentroDeRepetir: false,
            variables: variablesDeclaradas,
          );
        }
      }
    }

    // Variables declaradas que nadie usa: aviso, no error.
    if (variablesDeclaradas.isNotEmpty) {
      final usadas = <String>{
        for (final nodo in <VtpNodoFormula?>[
          ...condiciones,
          for (final declaracion in declaraciones) declaracion.expresion,
          for (final accion in acciones)
            if (accion is VtpAccionCalcularFormula) accion.expresion,
        ])
          if (nodo != null) ..._variablesDe(nodo),
      };
      for (final nombre in variablesDeclaradas) {
        if (!usadas.contains(nombre)) {
          hallazgos.add(
            VtpHallazgo.aviso(
              'La variable «$nombre» está declarada pero nadie la usa.',
            ),
          );
        }
      }
    }

    if (borradores.isNotEmpty) {
      hallazgos.add(
        VtpHallazgo.aviso(
          'Hay ${borradores.length} bloque${borradores.length == 1 ? '' : 's'} '
          'en la bandeja que no forma${borradores.length == 1 ? '' : 'n'} parte '
          'de la fórmula.',
        ),
      );
    }
    return hallazgos;
  }

  /// Nombres de variables que usa un árbol (con repetidos).
  static Iterable<String> _variablesDe(VtpNodoFormula raiz) sync* {
    if (raiz is VtpNodoVariable) {
      yield raiz.nombre.trim();
    }
    for (final hijo in raiz.hijos) {
      yield* _variablesDe(hijo);
    }
  }

  void _revisarNodo(
    VtpNodoFormula nodo,
    List<VtpHallazgo> hallazgos, {
    required bool dentroDeRepetir,
    Set<String> variables = const <String>{},
  }) {
    switch (nodo) {
      case VtpNodoNumero():
        if (!nodo.valor.isFinite) {
          hallazgos.add(
            VtpHallazgo.error('El número «${nodo.valor}» no es válido.'),
          );
        }
      case VtpNodoReferencia():
        if (!_referenciaValida.hasMatch(nodo.referencia)) {
          hallazgos.add(
            VtpHallazgo.error(
              'La referencia «${nodo.referencia}» no es válida (forma '
              'A1…G99, con .1 o .2 opcional).',
            ),
          );
        }
      case VtpNodoVariable():
        final nombre = nodo.nombre.trim();
        if (nombre.isEmpty) {
          hallazgos.add(
            const VtpHallazgo.error(
              'Un bloque de variable necesita un nombre.',
            ),
          );
        } else if (!variables.contains(nombre)) {
          hallazgos.add(
            VtpHallazgo.error(
              'La variable «$nombre» no está declarada en Declaraciones.',
            ),
          );
        }
      case VtpNodoCampo():
        // El campo ya viene de un enum cerrado: no hay nada que revisar.
        break;
      case VtpNodoIndice():
        if (!dentroDeRepetir) {
          hallazgos.add(
            const VtpHallazgo.aviso(
              'El índice solo existe dentro de un bloque Repetir; fuera de ahí '
              'la fórmula da error al ejecutarse.',
            ),
          );
        }
      case VtpNodoOperador():
        if (nodo.izquierda == null || nodo.derecha == null) {
          hallazgos.add(
            VtpHallazgo.error(
              'El bloque «${nodo.operador.simbolo}» tiene un hueco sin llenar.',
            ),
          );
        } else {
          _revisarNodo(
            nodo.izquierda!,
            hallazgos,
            dentroDeRepetir: dentroDeRepetir,
            variables: variables,
          );
          _revisarNodo(
            nodo.derecha!,
            hallazgos,
            dentroDeRepetir: dentroDeRepetir,
            variables: variables,
          );
        }
      case VtpNodoNegacion():
        if (nodo.expresion == null) {
          hallazgos.add(
            const VtpHallazgo.error(
              'El bloque «no» tiene un hueco sin llenar.',
            ),
          );
        } else {
          _revisarNodo(
            nodo.expresion!,
            hallazgos,
            dentroDeRepetir: dentroDeRepetir,
            variables: variables,
          );
        }
      case VtpNodoFuncion():
        if (nodo.argumento == null) {
          hallazgos.add(
            VtpHallazgo.error(
              'La función «${nodo.funcion.etiqueta}» tiene el argumento vacío.',
            ),
          );
        } else {
          _revisarNodo(
            nodo.argumento!,
            hallazgos,
            dentroDeRepetir: dentroDeRepetir,
            variables: variables,
          );
        }
      case VtpNodoSi():
        if (nodo.condicion == null ||
            nodo.entonces == null ||
            nodo.siNo == null) {
          hallazgos.add(
            const VtpHallazgo.error('El bloque Si tiene huecos sin llenar.'),
          );
        } else {
          _revisarNodo(
            nodo.condicion!,
            hallazgos,
            dentroDeRepetir: dentroDeRepetir,
            variables: variables,
          );
          _revisarNodo(
            nodo.entonces!,
            hallazgos,
            dentroDeRepetir: dentroDeRepetir,
            variables: variables,
          );
          _revisarNodo(
            nodo.siNo!,
            hallazgos,
            dentroDeRepetir: dentroDeRepetir,
            variables: variables,
          );
        }
      case VtpNodoRepetir():
        if (nodo.veces < 0 || nodo.veces > 1000) {
          hallazgos.add(
            const VtpHallazgo.error(
              'Repetir admite entre 0 y 1000 repeticiones.',
            ),
          );
        }
        if (nodo.cuerpo == null) {
          hallazgos.add(
            const VtpHallazgo.error('El bloque Repetir tiene el cuerpo vacío.'),
          );
        } else {
          _revisarNodo(
            nodo.cuerpo!,
            hallazgos,
            dentroDeRepetir: true,
            variables: variables,
          );
        }
    }
  }

  // --- compilación -----------------------------------------------------------

  /// Convierte el árbol dibujado en bloques visuales del motor VTP.
  ///
  /// Lanza [FormatException] si falta la condición o algún hueco obligatorio.
  VtpFormulaCompilada compilar() {
    if (condiciones.isEmpty) {
      throw const FormatException(
        'Falta la condición del filtro: arrastra una comparación o una lógica '
        'al enchufe grande de la mesa.',
      );
    }

    final declaracionesVisual = <VtpBloqueDeclaracion>[];
    final nombres = <String>{};
    for (final declaracion in declaraciones) {
      final nombre = declaracion.nombre.trim();
      final expresion = declaracion.expresion;
      if (nombre.isEmpty) {
        throw const FormatException(
          'Una declaración necesita un nombre de variable.',
        );
      }
      if (nombre.length > 30) {
        throw FormatException(
          'El nombre «$nombre» supera los 30 caracteres.',
        );
      }
      if (!nombres.add(nombre)) {
        throw FormatException(
          'La variable «$nombre» se declara dos veces.',
        );
      }
      if (expresion == null) {
        throw FormatException(
          'La declaración «$nombre» tiene la expresión vacía.',
        );
      }
      declaracionesVisual.add(
        VtpBloqueDeclaracion(declaracion.id, nombre, _compilarNodo(expresion)),
      );
    }

    final accionesVisual = <VtpBloqueAccion>[];
    for (final accion in acciones) {
      switch (accion) {
        case VtpAccionMarcarFormula():
          accionesVisual.add(
            VtpBloqueAccionMarcar(accion.id, accion.referencia),
          );
        case VtpAccionCalcularFormula():
          final expresion = accion.expresion;
          if (expresion == null) {
            throw FormatException(
              'El bloque Calcular «${accion.clave}» tiene la expresión vacía.',
            );
          }
          accionesVisual.add(
            VtpBloqueAccionCalcular(
              accion.id,
              accion.clave,
              _compilarNodo(expresion),
            ),
          );
      }
    }

    return VtpFormulaCompilada(
      declaraciones: declaracionesVisual,
      condicion: _compilarNodo(arbolCondiciones()),
      acciones: accionesVisual,
    );
  }

  VtpBloqueVisual _compilarNodo(VtpNodoFormula nodo) {
    switch (nodo) {
      case VtpNodoNumero():
        final valor = nodo.valor;
        return VtpBloqueConstante(
          nodo.id,
          valor is int ? VtpValor.entero(valor) : VtpValor.decimal(valor),
        );
      case VtpNodoReferencia():
        final referencia = nodo.referencia.trim();
        if (referencia.isEmpty || !_referenciaValida.hasMatch(referencia)) {
          throw FormatException(
            'La referencia «${nodo.referencia}» no es válida (forma A1…G99).',
          );
        }
        return VtpBloqueReferencia(nodo.id, referencia);
      case VtpNodoVariable():
        final nombre = nodo.nombre.trim();
        if (nombre.isEmpty) {
          throw const FormatException(
            'Un bloque de variable necesita un nombre.',
          );
        }
        return VtpBloqueVariable(nodo.id, nombre);
      case VtpNodoCampo():
        return VtpBloqueCampo(nodo.id, nodo.campo);
      case VtpNodoIndice():
        return VtpBloqueIndice(nodo.id);
      case VtpNodoOperador():
        final izquierda = nodo.izquierda;
        final derecha = nodo.derecha;
        if (izquierda == null || derecha == null) {
          throw FormatException(
            'El bloque «${nodo.operador.simbolo}» tiene un hueco sin llenar.',
          );
        }
        return VtpBloqueBinario(
          nodo.id,
          izquierda: _compilarNodo(izquierda),
          operador: nodo.operador,
          derecha: _compilarNodo(derecha),
        );
      case VtpNodoNegacion():
        final expresion = nodo.expresion;
        if (expresion == null) {
          throw const FormatException(
            'El bloque «no» tiene un hueco sin llenar.',
          );
        }
        return VtpBloqueNegacion(nodo.id, _compilarNodo(expresion));
      case VtpNodoFuncion():
        final argumento = nodo.argumento;
        if (argumento == null) {
          throw FormatException(
            'La función «${nodo.funcion.etiqueta}» tiene el argumento vacío.',
          );
        }
        return VtpBloqueFuncion(
          nodo.id,
          nodo.funcion,
          _compilarNodo(argumento),
        );
      case VtpNodoSi():
        final condicion = nodo.condicion;
        final entonces = nodo.entonces;
        final siNo = nodo.siNo;
        if (condicion == null || entonces == null || siNo == null) {
          throw const FormatException('El bloque Si tiene huecos sin llenar.');
        }
        return VtpBloqueCondicional(
          nodo.id,
          condicion: _compilarNodo(condicion),
          siVerdadero: _compilarNodo(entonces),
          siFalso: _compilarNodo(siNo),
        );
      case VtpNodoRepetir():
        if (nodo.veces < 0 || nodo.veces > 1000) {
          throw const FormatException(
            'Repetir admite entre 0 y 1000 repeticiones.',
          );
        }
        final cuerpo = nodo.cuerpo;
        if (cuerpo == null) {
          throw const FormatException(
            'El bloque Repetir tiene el cuerpo vacío.',
          );
        }
        return VtpBloqueRepetir(
          nodo.id,
          veces: nodo.veces,
          expresion: _compilarNodo(cuerpo),
        );
    }
  }

  // --- serialización ---------------------------------------------------------

  Map<String, dynamic> aJson() => <String, dynamic>{
    'version': 2,
    'filas': filasRejilla,
    'seleccion': seleccionRejilla.toList(growable: false),
    'declaraciones': declaraciones
        .map((declaracion) => declaracion.aJson())
        .toList(growable: false),
    'condiciones': condiciones
        .map((fila) => fila.aJson())
        .toList(growable: false),
    'conectores': <String>[
      for (final conector in conectores) conector.name,
    ],
    'acciones': acciones
        .map((accion) => accion.aJson())
        .toList(growable: false),
    'borradores': borradores
        .map((nodo) => nodo.aJson())
        .toList(growable: false),
  };

  /// Reconstruye un documento guardado con el formato 2.
  ///
  /// Acepta las fórmulas guardadas antes de las declaraciones y las filas
  /// múltiples: la clave antigua `condicion` se lee como una única fila.
  factory VtpDocumentoFormula.desdeJson(Map<String, dynamic> json) {
    if (json['version'] != 2) {
      throw const FormatException('La fórmula guardada no tiene el formato 2.');
    }
    final filas = json['filas'];
    final seleccion = json['seleccion'];
    final declaracionesJson = json['declaraciones'];
    final condicionesJson = json['condiciones'];
    final conectoresJson = json['conectores'];
    final accionesJson = json['acciones'];
    final borradoresJson = json['borradores'];
    if (filas is! int ||
        filas < 1 ||
        filas > kVtpFilasRejillaMaximo ||
        (seleccion != null && seleccion is! List) ||
        (declaracionesJson != null && declaracionesJson is! List) ||
        (condicionesJson != null && condicionesJson is! List) ||
        (conectoresJson != null && conectoresJson is! List) ||
        accionesJson is! List ||
        (borradoresJson != null && borradoresJson is! List)) {
      throw const FormatException(
        'La fórmula guardada contiene una estructura no válida.',
      );
    }

    final documento = VtpDocumentoFormula()..filasRejilla = filas;
    if (seleccion != null) {
      for (final casilla in seleccion as List) {
        if (casilla is! String || !_referenciaValida.hasMatch(casilla)) {
          throw const FormatException(
            'La rejilla guardada contiene casillas no válidas.',
          );
        }
        documento.seleccionRejilla.add(casilla);
      }
    }

    final ids = <String>{};
    var nodos = 0;

    VtpNodoFormula leerNodo(Object? valor, int profundidad) {
      if (valor is! Map) {
        throw const FormatException('Un bloque guardado no es válido.');
      }
      final nodo = _nodoDesdeJson(valor, ids, () {
        if (++nodos > kVtpNodosMaximo) {
          throw const FormatException(
            'La fórmula supera el límite de $kVtpNodosMaximo bloques guardados.',
          );
        }
      }, profundidad);
      return nodo;
    }

    if (declaracionesJson != null) {
      for (final declaracionJson in declaracionesJson) {
        if (declaracionJson is! Map) {
          throw const FormatException(
            'Una declaración guardada no es válida.',
          );
        }
        final id = declaracionJson['id'];
        final nombre = declaracionJson['nombre'];
        if (id is! String || !RegExp(r'^n\d+$').hasMatch(id)) {
          throw const FormatException(
            'Una declaración guardada tiene identidad no válida.',
          );
        }
        if (nombre is! String || nombre.trim().isEmpty || nombre.length > 30) {
          throw const FormatException(
            'El nombre de una declaración guardada no es válido.',
          );
        }
        if (!ids.add(id)) {
          throw FormatException('La identidad de bloque «$id» está duplicada.');
        }
        final expresionJson = declaracionJson['expresion'];
        documento.declaraciones.add(
          VtpDeclaracionFormula(
            id,
            nombre,
            expresionJson == null ? null : leerNodo(expresionJson, 0),
          ),
        );
      }
    }

    if (condicionesJson != null) {
      for (final filaJson in condicionesJson) {
        documento.condiciones.add(leerNodo(filaJson, 0));
      }
      if (conectoresJson != null) {
        if (conectoresJson.length != documento.condiciones.length - 1) {
          throw const FormatException(
            'Los conectores guardados no corresponden a las filas.',
          );
        }
        for (final conector in conectoresJson) {
          if (conector == 'y') {
            documento.conectores.add(VtpOperador.y);
          } else if (conector == 'o') {
            documento.conectores.add(VtpOperador.o);
          } else {
            throw const FormatException(
              'Un conector guardado no es válido (solo y/o).',
            );
          }
        }
      }
      if (documento.condiciones.length > 1 &&
          documento.conectores.length != documento.condiciones.length - 1) {
        throw const FormatException(
          'Los conectores guardados no corresponden a las filas.',
        );
      }
    } else {
      // Formato anterior: la condición única en la clave `condicion`.
      final condicionJson = json['condicion'];
      final condicion = condicionJson == null
          ? null
          : leerNodo(condicionJson, 0);
      if (condicion != null) {
        documento.condiciones.add(condicion);
      }
    }

    for (final accionJson in accionesJson) {
      if (accionJson is! Map) {
        throw const FormatException('Una acción guardada no es válida.');
      }
      final tipo = accionJson['tipo'];
      final id = accionJson['id'];
      if (id is! String || !RegExp(r'^n\d+$').hasMatch(id)) {
        throw const FormatException(
          'Una acción guardada tiene identidad no válida.',
        );
      }
      if (!ids.add(id)) {
        throw FormatException('La identidad de bloque «$id» está duplicada.');
      }
      switch (tipo) {
        case 'marcar':
          final referencia = accionJson['referencia'];
          if (referencia is! String ||
              !_referenciaValida.hasMatch(referencia)) {
            throw const FormatException(
              'La referencia de un bloque Marcar no es válida.',
            );
          }
          documento.acciones.add(VtpAccionMarcarFormula(id, referencia));
        case 'calcular':
          final clave = accionJson['clave'];
          if (clave is! String || clave.trim().isEmpty || clave.length > 60) {
            throw const FormatException(
              'La clave de un bloque Calcular no es válida.',
            );
          }
          final expresionJson = accionJson['expresion'];
          documento.acciones.add(
            VtpAccionCalcularFormula(
              id,
              clave,
              expresionJson == null ? null : leerNodo(expresionJson, 0),
            ),
          );
        default:
          throw const FormatException('Tipo de acción guardado no reconocido.');
      }
    }

    if (borradoresJson != null) {
      for (final borradorJson in borradoresJson) {
        documento.borradores.add(leerNodo(borradorJson, 0));
      }
    }

    documento._contador = _maximoNumeroId(ids) + 1;
    return documento;
  }

  /// Convierte una fórmula guardada por el editor anterior (lista plana de
  /// bloques infijos) al árbol del formato 2.
  factory VtpDocumentoFormula.desdeLegado(Map<String, dynamic> contenido) {
    final filasGuardadas = contenido['cantidadFilas'];
    final casillaGuardada = contenido['casillaSeleccionada'];
    final bloques = contenido['bloques'];
    if (bloques is! List) {
      throw const FormatException('La fórmula anterior no tiene bloques.');
    }
    if (bloques.length > kVtpNodosMaximo) {
      throw const FormatException(
        'La fórmula anterior supera el límite de bloques guardados.',
      );
    }

    final documento = VtpDocumentoFormula()
      ..filasRejilla = filasGuardadas is int
          ? filasGuardadas.clamp(1, kVtpFilasRejillaMaximo)
          : 2;
    if (casillaGuardada is String &&
        _referenciaValida.hasMatch(casillaGuardada)) {
      documento.seleccionRejilla.add(casillaGuardada);
    }

    final lector = _LectorLegado(
      bloques.cast<Map<dynamic, dynamic>>(),
      documento.crearId,
    );
    for (final bloque in bloques.cast<Map<dynamic, dynamic>>()) {
      final tipo = bloque['tipo'];
      if (tipo == 'marcar') {
        final referencia = bloque['parametro'];
        if (referencia is String && referencia.trim().isNotEmpty) {
          documento.acciones.add(
            VtpAccionMarcarFormula(documento.crearId(), referencia),
          );
        }
      } else if (tipo == 'calcular') {
        final clave = bloque['parametro'];
        final expresion = lector.parsearLista(bloque['expresion']);
        if (clave is String && clave.trim().isNotEmpty && expresion != null) {
          documento.acciones.add(
            VtpAccionCalcularFormula(documento.crearId(), clave, expresion),
          );
        }
      }
    }
    // Las acciones no forman parte de la secuencia infija del filtro.
    final expresiones = bloques
        .cast<Map<dynamic, dynamic>>()
        .where(
          (bloque) =>
              bloque['tipo'] != 'marcar' && bloque['tipo'] != 'calcular',
        )
        .toList(growable: false);
    documento.condicion = lector.parsearLista(expresiones);
    return documento;
  }
}

int _maximoNumeroId(Set<String> ids) {
  var maximo = 0;
  for (final id in ids) {
    final numero = int.tryParse(id.substring(1)) ?? 0;
    if (numero > maximo) maximo = numero;
  }
  return maximo;
}

/// Recorridos genéricos sobre el árbol de edición.
VtpNodoFormula? vtpBuscarNodo(VtpNodoFormula? raiz, String idBuscado) {
  if (raiz == null) return null;
  if (raiz.id == idBuscado) return raiz;
  for (final hijo in raiz.hijos) {
    final hallado = vtpBuscarNodo(hijo, idBuscado);
    if (hallado != null) return hallado;
  }
  return null;
}

/// Texto infijo legible de un árbol: `(A1.1 + 5) = x`.
/// Los huecos vacíos se muestran como `□`.
String vtpTextoFormula(VtpNodoFormula? raiz) {
  if (raiz == null) return '□';
  return switch (raiz) {
    VtpNodoNumero(:final valor) => valor.toString(),
    VtpNodoReferencia(:final referencia) => referencia,
    VtpNodoVariable(:final nombre) => nombre,
    VtpNodoCampo(:final campo) => campo.etiqueta,
    VtpNodoIndice() => 'índice',
    VtpNodoNegacion(:final expresion) => 'no ${vtpTextoFormula(expresion)}',
    VtpNodoFuncion(:final funcion, :final argumento) =>
      '${funcion.etiqueta}(${vtpTextoFormula(argumento)})',
    VtpNodoOperador(:final operador, :final izquierda, :final derecha) =>
      '(${vtpTextoFormula(izquierda)} ${operador.simbolo} '
      '${vtpTextoFormula(derecha)})',
    VtpNodoSi() => 'si(…)',
    VtpNodoRepetir(:final veces) => 'repetir($veces)',
  };
}

int vtpContarNodos(VtpNodoFormula? raiz) {
  if (raiz == null) return 0;
  var total = 1;
  for (final hijo in raiz.hijos) {
    total += vtpContarNodos(hijo);
  }
  return total;
}

int vtpProfundidad(VtpNodoFormula? raiz) {
  if (raiz == null) return 0;
  var maxima = 0;
  for (final hijo in raiz.hijos) {
    final profundidad = vtpProfundidad(hijo);
    if (profundidad > maxima) maxima = profundidad;
  }
  return 1 + maxima;
}

extension _ExtraerDescendiente on VtpNodoFormula {
  /// Extrae un descendiente (no la raíz) de este subárbol.
  VtpNodoFormula? extraerDescendiente(String idBuscado) {
    for (final hijo in hijos) {
      if (hijo.id == idBuscado) {
        anularHijo(hijo);
        return hijo;
      }
      final extraido = hijo.extraerDescendiente(idBuscado);
      if (extraido != null) return extraido;
    }
    return null;
  }
}

// --- serialización de nodos --------------------------------------------------

extension VtpNodoJson on VtpNodoFormula {
  Map<String, dynamic> aJson() {
    return switch (this) {
      VtpNodoNumero(:final valor) => <String, dynamic>{
        'tipo': 'numero',
        'id': id,
        'valor': valor,
      },
      VtpNodoReferencia(:final referencia) => <String, dynamic>{
        'tipo': 'referencia',
        'id': id,
        'referencia': referencia,
      },
      VtpNodoVariable(:final nombre) => <String, dynamic>{
        'tipo': 'variable',
        'id': id,
        'nombre': nombre,
      },
      VtpNodoCampo(:final campo) => <String, dynamic>{
        'tipo': 'campo',
        'id': id,
        'campo': campo.name,
      },
      VtpNodoIndice() => <String, dynamic>{'tipo': 'indice', 'id': id},
      VtpNodoOperador(:final operador, :final izquierda, :final derecha) =>
        <String, dynamic>{
          'tipo': 'operador',
          'id': id,
          'operador': operador.name,
          'izquierda': izquierda?.aJson(),
          'derecha': derecha?.aJson(),
        },
      VtpNodoNegacion(:final expresion) => <String, dynamic>{
        'tipo': 'negacion',
        'id': id,
        'expresion': expresion?.aJson(),
      },
      VtpNodoFuncion(:final funcion, :final argumento) => <String, dynamic>{
        'tipo': 'funcion',
        'id': id,
        'funcion': funcion.name,
        'argumento': argumento?.aJson(),
      },
      VtpNodoSi(:final condicion, :final entonces, :final siNo) =>
        <String, dynamic>{
          'tipo': 'si',
          'id': id,
          'condicion': condicion?.aJson(),
          'entonces': entonces?.aJson(),
          'siNo': siNo?.aJson(),
        },
      VtpNodoRepetir(:final veces, :final cuerpo) => <String, dynamic>{
        'tipo': 'repetir',
        'id': id,
        'veces': veces,
        'cuerpo': cuerpo?.aJson(),
      },
    };
  }
}

extension VtpAccionJson on VtpAccionFormula {
  Map<String, dynamic> aJson() {
    return switch (this) {
      VtpAccionMarcarFormula(:final referencia) => <String, dynamic>{
        'tipo': 'marcar',
        'id': id,
        'referencia': referencia,
      },
      VtpAccionCalcularFormula(:final clave, :final expresion) =>
        <String, dynamic>{
          'tipo': 'calcular',
          'id': id,
          'clave': clave,
          'expresion': expresion?.aJson(),
        },
    };
  }
}

extension VtpDeclaracionJson on VtpDeclaracionFormula {
  Map<String, dynamic> aJson() => <String, dynamic>{
    'tipo': 'definir',
    'id': id,
    'nombre': nombre,
    'expresion': expresion?.aJson(),
  };
}

/// Reconstruye un nodo a partir de su JSON. [reservarId] se llama una vez por
/// nodo creado para contabilizar el límite de bloques guardados.
VtpNodoFormula _nodoDesdeJson(
  Map<dynamic, dynamic> json,
  Set<String> ids,
  void Function() reservarId,
  int profundidad,
) {
  if (profundidad > kVtpProfundidadMaxima) {
    throw const FormatException(
      'La fórmula guardada supera la profundidad permitida.',
    );
  }
  final tipo = json['tipo'];
  final id = json['id'];
  if (id is! String || !RegExp(r'^n\d+$').hasMatch(id)) {
    throw const FormatException(
      'Un bloque guardado tiene identidad no válida.',
    );
  }
  if (!ids.add(id)) {
    throw FormatException('La identidad de bloque «$id» está duplicada.');
  }
  reservarId();

  VtpNodoFormula crear(Map<dynamic, dynamic> fuente) =>
      _nodoDesdeJson(fuente, ids, reservarId, profundidad + 1);

  switch (tipo) {
    case 'numero':
      final valor = json['valor'];
      if (valor is! num || !valor.isFinite) {
        throw const FormatException('Un número guardado no es válido.');
      }
      return VtpNodoNumero(id, valor);
    case 'referencia':
      final referencia = json['referencia'];
      if (referencia is! String || !_referenciaValida.hasMatch(referencia)) {
        throw const FormatException('Una referencia guardada no es válida.');
      }
      return VtpNodoReferencia(id, referencia);
    case 'variable':
      final nombre = json['nombre'];
      if (nombre is! String || nombre.trim().isEmpty || nombre.length > 30) {
        throw const FormatException(
          'El nombre de una variable guardada no es válido.',
        );
      }
      return VtpNodoVariable(id, nombre);
    case 'campo':
      final campo = _campoDesdeNombre(json['campo']);
      return VtpNodoCampo(id, campo);
    case 'indice':
      return VtpNodoIndice(id);
    case 'operador':
      final operador = _operadorDesdeNombre(json['operador']);
      final izquierdaJson = json['izquierda'];
      final derechaJson = json['derecha'];
      return VtpNodoOperador(
        id,
        operador: operador,
        izquierda: izquierdaJson == null ? null : crear(izquierdaJson),
        derecha: derechaJson == null ? null : crear(derechaJson),
      );
    case 'negacion':
      final expresionJson = json['expresion'];
      return VtpNodoNegacion(
        id,
        expresionJson == null ? null : crear(expresionJson),
      );
    case 'funcion':
      final funcion = _funcionDesdeNombre(json['funcion']);
      final argumentoJson = json['argumento'];
      return VtpNodoFuncion(
        id,
        funcion,
        argumentoJson == null ? null : crear(argumentoJson),
      );
    case 'si':
      final condicionJson = json['condicion'];
      final entoncesJson = json['entonces'];
      final siNoJson = json['siNo'];
      return VtpNodoSi(
        id,
        condicion: condicionJson == null ? null : crear(condicionJson),
        entonces: entoncesJson == null ? null : crear(entoncesJson),
        siNo: siNoJson == null ? null : crear(siNoJson),
      );
    case 'repetir':
      final veces = json['veces'];
      if (veces is! int || veces < 0 || veces > 1000) {
        throw const FormatException(
          'Las repeticiones guardadas no son válidas.',
        );
      }
      final cuerpoJson = json['cuerpo'];
      return VtpNodoRepetir(
        id,
        veces: veces,
        cuerpo: cuerpoJson == null ? null : crear(cuerpoJson),
      );
    default:
      throw const FormatException('Tipo de bloque guardado no reconocido.');
  }
}

VtpCampoContexto _campoDesdeNombre(Object? nombre) {
  return switch (nombre) {
    'fecha' => VtpCampoContexto.fecha,
    'turno' => VtpCampoContexto.turno,
    'posicion' => VtpCampoContexto.posicion,
    _ => throw const FormatException(
      'Dato de contexto guardado no reconocido.',
    ),
  };
}

VtpOperador _operadorDesdeNombre(Object? nombre) {
  final valores = {
    for (final operador in VtpOperador.values) operador.name: operador,
  };
  final operador = nombre is String ? valores[nombre] : null;
  if (operador == null) {
    throw const FormatException('Operador guardado no reconocido.');
  }
  return operador;
}

VtpFuncion _funcionDesdeNombre(Object? nombre) {
  final valores = {
    for (final funcion in VtpFuncion.values) funcion.name: funcion,
  };
  final funcion = nombre is String ? valores[nombre] : null;
  if (funcion == null) {
    throw const FormatException('Función guardada no reconocida.');
  }
  return funcion;
}

/// Conversión de la secuencia infija del editor anterior al árbol del
/// formato 2, respetando la precedencia que aquel aplicaba.
class _LectorLegado {
  _LectorLegado(this._bloques, this._crearId);

  final List<Map<dynamic, dynamic>> _bloques;
  final String Function() _crearId;
  int _indice = 0;

  /// Analiza una lista de bloques (la raíz o una rama) y devuelve el árbol,
  /// o `null` si la lista está vacía.
  VtpNodoFormula? parsearLista(Object? lista) {
    if (lista is! List) {
      throw const FormatException('Una rama guardada no es válida.');
    }
    final bloques = lista.cast<Map<dynamic, dynamic>>();
    if (bloques.isEmpty) return null;
    return _LectorLegado(bloques, _crearId)._parsear();
  }

  VtpNodoFormula _parsear() {
    final resultado = _expresion(0);
    if (_indice != _bloques.length) {
      throw const FormatException(
        'La fórmula anterior tiene bloques en un orden que no se puede convertir.',
      );
    }
    return resultado;
  }

  VtpNodoFormula _expresion(int precedenciaMinima) {
    var izquierda = _primario();
    while (_indice < _bloques.length) {
      final bloque = _bloques[_indice];
      final tipo = bloque['tipo'];
      if (tipo != 'operacion' && tipo != 'comparacion') break;
      final info = _leerOperador(bloque['parametro']);
      if (info.$2 < precedenciaMinima) break;
      _indice++;
      if (_indice >= _bloques.length) {
        throw FormatException(
          'Falta un valor después de «${bloque['parametro']}».',
        );
      }
      final derecha = _expresion(info.$2 + 1);
      izquierda = VtpNodoOperador(
        _crearId(),
        operador: info.$1,
        izquierda: izquierda,
        derecha: derecha,
      );
    }
    return izquierda;
  }

  VtpNodoFormula _primario() {
    if (_indice >= _bloques.length) {
      throw const FormatException('Falta un valor en la fórmula anterior.');
    }
    final bloque = _bloques[_indice++];
    final tipo = bloque['tipo'];
    final parametro = bloque['parametro'];
    switch (tipo) {
      case 'numero':
        final numero = parametro is String || parametro is num
            ? num.tryParse('$parametro')
            : null;
        if (numero == null || !numero.isFinite) {
          throw const FormatException('Un número guardado no es válido.');
        }
        return VtpNodoNumero(_crearId(), numero);
      case 'referencia':
        if (parametro is! String || !_referenciaValida.hasMatch(parametro)) {
          throw const FormatException('Una referencia guardada no es válida.');
        }
        return VtpNodoReferencia(_crearId(), parametro);
      case 'campo':
        final campo = switch ('$parametro'.trim().toLowerCase()) {
          'fecha' => VtpCampoContexto.fecha,
          'turno' => VtpCampoContexto.turno,
          'posicion' || 'posición' => VtpCampoContexto.posicion,
          _ => throw const FormatException(
            'Dato de contexto guardado no reconocido.',
          ),
        };
        return VtpNodoCampo(_crearId(), campo);
      case 'indice':
        return VtpNodoIndice(_crearId());
      case 'funcion':
        final funcion = _leerFuncion('$parametro');
        if (_indice >= _bloques.length) {
          throw FormatException(
            'La función «$parametro» necesita un argumento.',
          );
        }
        return VtpNodoFuncion(_crearId(), funcion, _primario());
      case 'repetir':
        final veces = int.tryParse('$parametro'.trim());
        if (veces == null || veces < 0 || veces > 1000) {
          throw const FormatException(
            'Repetir admite entre 0 y 1000 iteraciones.',
          );
        }
        final cuerpo = parsearLista(bloque['expresion']);
        if (cuerpo == null) {
          throw const FormatException(
            'El bloque Repetir guardado necesita una expresión.',
          );
        }
        return VtpNodoRepetir(_crearId(), veces: veces, cuerpo: cuerpo);
      case 'condicion':
        final condicion = parsearLista(bloque['condicion']);
        final siVerdadero = parsearLista(bloque['siVerdadero']);
        final siFalso = parsearLista(bloque['siFalso']);
        if (condicion == null || siVerdadero == null || siFalso == null) {
          throw const FormatException('El bloque SI guardado está incompleto.');
        }
        return VtpNodoSi(
          _crearId(),
          condicion: condicion,
          entonces: siVerdadero,
          siNo: siFalso,
        );
      default:
        throw const FormatException(
          'Un bloque guardado no se puede usar como valor.',
        );
    }
  }

  (VtpOperador, int) _leerOperador(Object? texto) {
    return switch ('$texto'.trim().toLowerCase()) {
      '+' => (VtpOperador.sumar, 4),
      '-' => (VtpOperador.restar, 4),
      '*' || 'x' || '×' => (VtpOperador.multiplicar, 5),
      '/' || '÷' => (VtpOperador.dividir, 5),
      '%' => (VtpOperador.modulo, 5),
      '>' => (VtpOperador.mayor, 3),
      '<' => (VtpOperador.menor, 3),
      '>=' => (VtpOperador.mayorIgual, 3),
      '<=' => (VtpOperador.menorIgual, 3),
      '=' || '==' => (VtpOperador.igual, 3),
      '!=' || '<>' => (VtpOperador.distinto, 3),
      'y' || '&&' => (VtpOperador.y, 2),
      'o' || '||' => (VtpOperador.o, 1),
      _ => throw FormatException('Operador guardado no reconocido: «$texto».'),
    };
  }

  VtpFuncion _leerFuncion(String texto) {
    return switch (texto.trim().toLowerCase()) {
      'decena' => VtpFuncion.decena,
      'terminal' => VtpFuncion.terminal,
      'inverso' => VtpFuncion.inverso,
      'esdigito' || 'es dígito' => VtpFuncion.esDigito,
      'espareja' || 'es pareja' => VtpFuncion.esPareja,
      'espar' || 'es par' => VtpFuncion.esPar,
      'esimpar' || 'es impar' => VtpFuncion.esImpar,
      'sumacifras' || 'suma cifras' => VtpFuncion.sumaCifras,
      'diasemana' || 'día semana' || 'dia semana' => VtpFuncion.diaSemana,
      'diames' || 'día mes' || 'dia mes' => VtpFuncion.diaMes,
      'mes' => VtpFuncion.mes,
      'semanaanio' || 'semana año' || 'semana ano' => VtpFuncion.semanaAnio,
      'contarverdaderos' || 'contar verdaderos' => VtpFuncion.contarVerdaderos,
      _ => throw FormatException('Función guardada no reconocida: «$texto».'),
    };
  }
}
