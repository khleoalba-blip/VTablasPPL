import 'vtp_language.dart';

/// Acciones declarativas disponibles al terminar de evaluar una condición.
///
/// Las acciones producen una descripción del resultado; no modifican la
/// rejilla original ni ejecutan código arbitrario.
sealed class VtpAccionResultado {
  const VtpAccionResultado();
}

/// Marca una casilla de la aparición coincidente.
class VtpAccionMarcar extends VtpAccionResultado {
  const VtpAccionMarcar(this.referencia);
  final String referencia;
}

/// Calcula y publica un valor con una clave identificadora.
class VtpAccionCalcular extends VtpAccionResultado {
  const VtpAccionCalcular(this.clave, this.expresion);
  final String clave;
  final VtpExpresion expresion;
}

/// Declaración de variable: se evalúa antes de la condición y su valor queda
/// disponible para la condición y las acciones de esa misma aparición.
class VtpDeclaracion extends VtpAccionResultado {
  const VtpDeclaracion(this.nombre, this.expresion);
  final String nombre;
  final VtpExpresion expresion;
}

enum VtpEstadoAparicion { aceptada, rechazada, error }

class VtpMarca {
  const VtpMarca({required this.referencia, required this.valor});

  /// Referencia original del patrón, no la coordenada física mapeada.
  final String referencia;
  final VtpValor valor;
}

class VtpCalculo {
  const VtpCalculo({required this.clave, required this.valor});

  final String clave;
  final VtpValor valor;
}

class VtpResultadoRegla {
  VtpResultadoRegla._({
    required this.indice,
    required this.estado,
    List<VtpMarca> marcas = const [],
    List<VtpCalculo> calculos = const [],
    List<VtpCalculo> variables = const [],
    this.estadoSorteo,
    this.turnoSorteo,
    this.error,
  })  : marcas = List.unmodifiable(marcas),
        calculos = List.unmodifiable(calculos),
        variables = List.unmodifiable(variables);

  final int indice;
  final VtpEstadoAparicion estado;
  final List<VtpMarca> marcas;
  final List<VtpCalculo> calculos;

  /// Valores que dejaron las declaraciones en esta aparición.
  final List<VtpCalculo> variables;
  final String? estadoSorteo;
  final String? turnoSorteo;
  final String? error;
}

class VtpLoteRegla {
  VtpLoteRegla(Iterable<VtpResultadoRegla> resultados)
      : resultados = List.unmodifiable(resultados);

  final List<VtpResultadoRegla> resultados;

  int get total => resultados.length;
  int get aceptadas =>
      resultados.where((r) => r.estado == VtpEstadoAparicion.aceptada).length;
  int get rechazadas =>
      resultados.where((r) => r.estado == VtpEstadoAparicion.rechazada).length;
  int get errores =>
      resultados.where((r) => r.estado == VtpEstadoAparicion.error).length;
}

/// Regla VTP: primero corre las declaraciones (de arriba abajo), luego la
/// condición —que ya puede leer las variables— y si es verdadera ejecuta las
/// acciones; si es falsa rechaza la aparición. Los errores quedan aislados.
///
/// Las salidas son transaccionales por aparición: si una declaración, la
/// condición o una acción falla, no se publican marcas, cálculos ni variables
/// parciales de esa misma aparición.
class VtpReglaResultado {
  VtpReglaResultado({
    required this.condicion,
    List<VtpDeclaracion> declaraciones = const [],
    Iterable<VtpAccionResultado> acciones = const [],
  })  : declaraciones = List.unmodifiable(declaraciones),
        acciones = List.unmodifiable(acciones) {
    final nombres = <String>{};
    for (final declaracion in this.declaraciones) {
      final nombre = declaracion.nombre.trim();
      if (nombre.isEmpty) {
        throw const VtpError('Una declaración necesita un nombre de variable.');
      }
      if (!nombres.add(nombre)) {
        throw VtpError('La variable «$nombre» se declara dos veces.');
      }
    }
    final claves = <String>{};
    for (final accion in this.acciones) {
      if (accion is VtpAccionCalcular) {
        final clave = accion.clave.trim();
        if (clave.isEmpty) {
          throw const VtpError('La clave de un cálculo no puede estar vacía.');
        }
        if (!claves.add(clave)) {
          throw VtpError('La clave de cálculo "$clave" está repetida.');
        }
      }
    }
  }

  final VtpExpresion condicion;
  final List<VtpDeclaracion> declaraciones;
  final List<VtpAccionResultado> acciones;

  VtpLoteRegla evaluar(
    Iterable<VtpContexto> apariciones, {
    VtpInterprete interprete = const VtpInterprete(),
  }) {
    final resultados = <VtpResultadoRegla>[];
    var indice = 0;

    for (final contexto in apariciones) {
      indice++;
      try {
        // Declaraciones: de arriba abajo, cada una puede leer las anteriores.
        var contextoDeclarado = contexto;
        final variables = <VtpCalculo>[];
        if (this.declaraciones.isNotEmpty) {
          final valores = <String, VtpValor>{};
          for (final declaracion in this.declaraciones) {
            final valor = interprete.evaluar(declaracion.expresion, contextoDeclarado);
            valores[declaracion.nombre] = valor;
            variables.add(VtpCalculo(clave: declaracion.nombre, valor: valor));
            contextoDeclarado = contexto.conVariables(valores);
          }
        }

        final valorCondicion = interprete.evaluar(condicion, contextoDeclarado);
        if (valorCondicion.tipo != VtpTipoDato.logico) {
          throw const VtpError(
            'La condición de la regla debe producir verdadero o falso.',
          );
        }
        if (!valorCondicion.booleano) {
          resultados.add(VtpResultadoRegla._(
            indice: indice,
            estado: VtpEstadoAparicion.rechazada,
            estadoSorteo: contexto.estado,
            turnoSorteo: contexto.turno?.valor as String?,
          ));
          continue;
        }

        final marcas = <VtpMarca>[];
        final calculos = <VtpCalculo>[];
        for (final accion in acciones) {
          if (accion is VtpAccionMarcar) {
            final valor = contexto.resolver(accion.referencia);
            marcas.add(VtpMarca(
              referencia: accion.referencia,
              valor: valor,
            ));
          } else if (accion is VtpAccionCalcular) {
            calculos.add(VtpCalculo(
              clave: accion.clave,
              valor: interprete.evaluar(accion.expresion, contextoDeclarado),
            ));
          } else {
            throw const VtpError('Acción VTP no reconocida.');
          }
        }

        resultados.add(VtpResultadoRegla._(
          indice: indice,
          estado: VtpEstadoAparicion.aceptada,
          estadoSorteo: contexto.estado,
          turnoSorteo: contexto.turno?.valor as String?,
          marcas: marcas,
          calculos: calculos,
          variables: variables,
        ));
      } on VtpError catch (error) {
        resultados.add(VtpResultadoRegla._(
          indice: indice,
          estado: VtpEstadoAparicion.error,
          estadoSorteo: contexto.estado,
          turnoSorteo: contexto.turno?.valor as String?,
          error: error.mensaje,
        ));
      }
    }

    return VtpLoteRegla(resultados);
  }
}
