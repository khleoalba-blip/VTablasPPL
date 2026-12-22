import 'vtp_actions.dart';
import 'vtp_language.dart';

/// Modelo independiente de los bloques visuales. Cada bloque tiene una
/// identidad estable suministrada por el editor y conexiones tipadas por
/// estructura; nunca contiene código fuente ejecutable.
sealed class VtpBloqueVisual {
  const VtpBloqueVisual(this.id);
  final String id;
}

class VtpBloqueConstante extends VtpBloqueVisual {
  const VtpBloqueConstante(super.id, this.valor);
  final VtpValor valor;
}

class VtpBloqueReferencia extends VtpBloqueVisual {
  const VtpBloqueReferencia(super.id, this.referencia);
  final String referencia;
}

/// Lectura de una variable declarada en la sección Declaraciones.
class VtpBloqueVariable extends VtpBloqueVisual {
  const VtpBloqueVariable(super.id, this.nombre);
  final String nombre;
}

class VtpBloqueCampo extends VtpBloqueVisual {
  const VtpBloqueCampo(super.id, this.campo);
  final VtpCampoContexto campo;
}

class VtpBloqueIndice extends VtpBloqueVisual {
  const VtpBloqueIndice(super.id);
}

class VtpBloqueBinario extends VtpBloqueVisual {
  const VtpBloqueBinario(
    super.id, {
    required this.izquierda,
    required this.operador,
    required this.derecha,
  });
  final VtpBloqueVisual izquierda;
  final VtpOperador operador;
  final VtpBloqueVisual derecha;
}

class VtpBloqueFuncion extends VtpBloqueVisual {
  const VtpBloqueFuncion(super.id, this.funcion, this.argumento);
  final VtpFuncion funcion;
  final VtpBloqueVisual argumento;
}

class VtpBloqueNegacion extends VtpBloqueVisual {
  const VtpBloqueNegacion(super.id, this.expresion);
  final VtpBloqueVisual expresion;
}

class VtpBloqueCondicional extends VtpBloqueVisual {
  const VtpBloqueCondicional(
    super.id, {
    required this.condicion,
    required this.siVerdadero,
    required this.siFalso,
  });
  final VtpBloqueVisual condicion;
  final VtpBloqueVisual siVerdadero;
  final VtpBloqueVisual siFalso;
}

class VtpBloqueRepetir extends VtpBloqueVisual {
  const VtpBloqueRepetir(super.id, {required this.veces, required this.expresion});
  final int veces;
  final VtpBloqueVisual expresion;
}

sealed class VtpBloqueAccion {
  const VtpBloqueAccion(this.id);
  final String id;
}

class VtpBloqueAccionMarcar extends VtpBloqueAccion {
  const VtpBloqueAccionMarcar(super.id, this.referencia);
  final String referencia;
}

class VtpBloqueAccionCalcular extends VtpBloqueAccion {
  const VtpBloqueAccionCalcular(super.id, this.clave, this.expresion);
  final String clave;
  final VtpBloqueVisual expresion;
}

/// Declaración visual: define una variable que la condición puede leer.
/// Corre antes que la condición, de arriba abajo, en cada aparición.
class VtpBloqueDeclaracion {
  const VtpBloqueDeclaracion(this.id, this.nombre, this.expresion);

  final String id;
  final String nombre;
  final VtpBloqueVisual expresion;
}

/// Convierte el árbol que dibuja el editor en el AST ejecutable de VTP.
/// Valida identidades, profundidad y parámetros estructurales antes de crear
/// la regla. El intérprete sigue siendo el único que evalúa los resultados.
class VtpCompiladorVisual {
  const VtpCompiladorVisual({this.profundidadMaxima = 64});

  final int profundidadMaxima;

  VtpReglaResultado compilarRegla({
    required VtpBloqueVisual condicion,
    Iterable<VtpBloqueDeclaracion> declaraciones = const [],
    Iterable<VtpBloqueAccion> acciones = const [],
  }) {
    final ids = <String>{};
    final condicionAst = _compilar(condicion, ids, 0);

    final declaracionesAst = <VtpDeclaracion>[];
    final nombres = <String>{};
    for (final declaracion in declaraciones) {
      _registrarId(declaracion.id, ids);
      final nombre = declaracion.nombre.trim();
      if (nombre.isEmpty) {
        throw const VtpError('Una declaración necesita un nombre de variable.');
      }
      if (nombre.length > 30) {
        throw const VtpError('El nombre «$nombre» supera los 30 caracteres.');
      }
      if (!nombres.add(nombre)) {
        throw VtpError('La variable «$nombre» se declara dos veces.');
      }
      declaracionesAst.add(VtpDeclaracion(nombre, _compilar(declaracion.expresion, ids, 0)));
    }

    final accionesAst = <VtpAccionResultado>[];

    for (final accion in acciones) {
      _registrarId(accion.id, ids);
      if (accion is VtpBloqueAccionMarcar) {
        if (accion.referencia.trim().isEmpty) {
          throw const VtpError('La referencia del bloque Marcar no puede estar vacía.');
        }
        accionesAst.add(VtpAccionMarcar(accion.referencia));
      } else if (accion is VtpBloqueAccionCalcular) {
        accionesAst.add(VtpAccionCalcular(
          accion.clave,
          _compilar(accion.expresion, ids, 0),
        ));
      } else {
        throw const VtpError('Bloque de acción visual no reconocido.');
      }
    }

    return VtpReglaResultado(
      condicion: condicionAst,
      declaraciones: declaracionesAst,
      acciones: accionesAst,
    );
  }

  VtpExpresion _compilar(
    VtpBloqueVisual bloque,
    Set<String> ids,
    int profundidad,
  ) {
    if (profundidad > profundidadMaxima) {
      throw VtpError('La fórmula supera la profundidad máxima ($profundidadMaxima).');
    }
    _registrarId(bloque.id, ids);
    VtpExpresion hijo(VtpBloqueVisual valor) =>
        _compilar(valor, ids, profundidad + 1);

    if (bloque is VtpBloqueConstante) return VtpConstante(bloque.valor);
    if (bloque is VtpBloqueReferencia) {
      if (bloque.referencia.trim().isEmpty) {
        throw const VtpError('La referencia de casilla no puede estar vacía.');
      }
      return VtpReferencia(bloque.referencia);
    }
    if (bloque is VtpBloqueVariable) {
      final nombre = bloque.nombre.trim();
      if (nombre.isEmpty) {
        throw const VtpError('El nombre de la variable está vacío.');
      }
      return VtpReferenciaVariable(nombre);
    }
    if (bloque is VtpBloqueCampo) return VtpReferenciaCampo(bloque.campo);
    if (bloque is VtpBloqueIndice) return const VtpIndiceRepeticion();
    if (bloque is VtpBloqueBinario) {
      return VtpBinaria(
        hijo(bloque.izquierda),
        bloque.operador,
        hijo(bloque.derecha),
      );
    }
    if (bloque is VtpBloqueFuncion) {
      return VtpLlamada(bloque.funcion, hijo(bloque.argumento));
    }
    if (bloque is VtpBloqueNegacion) {
      return VtpNegacion(hijo(bloque.expresion));
    }
    if (bloque is VtpBloqueCondicional) {
      return VtpCondicional(
        condicion: hijo(bloque.condicion),
        siVerdadero: hijo(bloque.siVerdadero),
        siFalso: hijo(bloque.siFalso),
      );
    }
    if (bloque is VtpBloqueRepetir) {
      if (bloque.veces < 0 || bloque.veces > 1000) {
        throw const VtpError('Repetir admite entre 0 y 1000 iteraciones.');
      }
      return VtpRepetir(veces: bloque.veces, expresion: hijo(bloque.expresion));
    }
    throw const VtpError('Bloque visual no reconocido.');
  }

  void _registrarId(String id, Set<String> ids) {
    final normalizado = id.trim();
    if (normalizado.isEmpty) {
      throw const VtpError('Todo bloque visual debe tener una identidad.');
    }
    if (!ids.add(normalizado)) {
      throw VtpError('La identidad de bloque "$normalizado" está duplicada.');
    }
  }
}
