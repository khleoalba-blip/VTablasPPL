import '../models/sorteo.dart';

/// Métodos de predicción de la app de referencia.
///
/// - `horario` (EH): mismo estado y turno, sorteos consecutivos.
/// - `estado`: todos los turnos del estado en orden cronológico.
/// - `arriba`: mismo turno, salto de 7 (misma fecha de la semana siguiente).
/// - `izquierdo` (LI): salto de 8.
/// - `derecho` (LD): salto de 6.
enum MetodoPrediccion {
  horario('Por horario', 'EH', 1),
  estado('Por estado', 'EST', 1),
  arriba('Hacia arriba', 'ARR', 7),
  izquierdo('Lateral izquierdo', 'LI', 8),
  derecho('Lateral derecho', 'LD', 6);

  const MetodoPrediccion(this.nombre, this.sigla, this.paso);

  final String nombre;
  final String sigla;
  final int paso;

  bool get esPorEstado => this == MetodoPrediccion.estado;
}

class PrediccionFijo {
  const PrediccionFijo({
    required this.fijo,
    required this.frecuencia,
    required this.confianza,
  });

  final int fijo;
  final int frecuencia;
  final double confianza;

  String get etiqueta => fijo.toString().padLeft(2, '0');
}

class ResultadoMetodo {
  const ResultadoMetodo({
    required this.metodo,
    required this.tamanio,
    required this.entrada,
    required this.observaciones,
    required this.predicciones,
    this.coincidencias = const <Coincidencia>[],
    this.error,
  });

  final MetodoPrediccion metodo;
  final int tamanio;
  final List<int> entrada;
  final int observaciones;
  final List<PrediccionFijo> predicciones;
  final List<Coincidencia> coincidencias;
  final String? error;

  bool get vacio => predicciones.isEmpty;
}

/// Una coincidencia encontrada: qué fecha cerró la secuencia y qué sorteo se
/// predijo después, con el peso aplicado.
class Coincidencia {
  const Coincidencia({
    required this.fechaSecuencia,
    required this.fechaPredicha,
    required this.fijo,
    required this.peso,
  });

  final String fechaSecuencia;
  final String fechaPredicha;
  final int fijo;
  final int peso;

  String get etiqueta => fijo.toString().padLeft(2, '0');
}

class FijoConvergido {
  const FijoConvergido({
    required this.fijo,
    required this.frecuencia,
    required this.porcentaje,
  });

  final int fijo;
  final int frecuencia;
  final double porcentaje;

  bool get esDoble => fijo ~/ 10 == fijo % 10;

  String get etiqueta => fijo.toString().padLeft(2, '0');
}

class ConteoDigito {
  const ConteoDigito(this.digito, this.frecuencia);
  final int digito;
  final int frecuencia;
}

class Convergencia {
  const Convergencia({
    required this.top,
    required this.decenas,
    required this.terminales,
    required this.metodos,
    required this.total,
    required this.combinaciones,
    required this.ultimaFecha,
    required this.ordenUltimo,
    required this.reciente,
    required this.registrosTurno,
    required this.registrosEstado,
  });

  final List<FijoConvergido> top;
  final List<ConteoDigito> decenas;
  final List<ConteoDigito> terminales;
  final List<ResultadoMetodo> metodos;
  final int total;
  final int combinaciones;
  final String? ultimaFecha;
  final int ordenUltimo;

  /// Últimos fijos del turno elegido, para el patrón de colores.
  final List<int> reciente;

  /// Sorteos usados por los métodos: el turno completo y todo el estado.
  final int registrosTurno;
  final int registrosEstado;

  bool get vacio => top.isEmpty;
}

/// Motor que ejecuta los cinco métodos con varias longitudes de secuencia y
/// suma sus frecuencias por fijo.
class MotorPrediccion {
  MotorPrediccion({required this.datos});

  final List<Sorteo> datos;

  static const List<int> tamaniosPorDefecto = <int>[4, 3, 2];

  Convergencia calcular({
    required String estado,
    required String turno,
    List<int> tamanios = tamaniosPorDefecto,
  }) {
    final porTurno = _entradasTurno(estado, turno);
    final porEstado = _entradasEstado(estado);

    // La secuencia de entrada sale siempre del turno elegido (los últimos 4
    // sorteos), y la misma se usa para los cinco métodos, igual que en la app
    // original.
    final desde = porTurno.length > 4 ? porTurno.length - 4 : 0;
    final valores = <int>[
      for (var i = desde; i < porTurno.length; i++) porTurno[i].fijo,
    ];

    final acumulado = <int, int>{};
    final resultados = <ResultadoMetodo>[];
    var total = 0;
    var combinaciones = 0;

    for (final metodo in MetodoPrediccion.values) {
      final lista = metodo.esPorEstado ? porEstado : porTurno;
      if (lista.isEmpty) continue;

      for (final tamanio in tamanios) {
        if (valores.length < tamanio) continue;
        combinaciones++;

        final secuencia = valores.sublist(valores.length - tamanio);
        final resultado = _buscar(
          metodo: metodo,
          historico: lista,
          secuencia: secuencia,
          tamanio: tamanio,
          turnoObjetivo: turno,
        );
        resultados.add(resultado);
        if (resultado.vacio) continue;

        for (final prediccion in resultado.predicciones) {
          acumulado[prediccion.fijo] =
              (acumulado[prediccion.fijo] ?? 0) + prediccion.frecuencia;
          total += prediccion.frecuencia;
        }
      }
    }

    final ordenados = acumulado.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });

    final top = ordenados
        .take(10)
        .map(
          (e) => FijoConvergido(
            fijo: e.key,
            frecuencia: e.value,
            porcentaje: total > 0 ? e.value / total * 100 : 0,
          ),
        )
        .toList();

    final decenas = _conteoPorDigito(acumulado, (fijo) => fijo ~/ 10);
    final terminales = _conteoPorDigito(acumulado, (fijo) => fijo % 10);

    return Convergencia(
      top: top,
      decenas: decenas,
      terminales: terminales,
      metodos: resultados,
      total: total,
      combinaciones: combinaciones,
      ultimaFecha: porTurno.isEmpty ? null : porTurno.last.fecha,
      ordenUltimo: porTurno.isEmpty ? 0 : porTurno.last.orden,
      reciente: porTurno
          .skip(porTurno.length > 20 ? porTurno.length - 20 : 0)
          .map((e) => e.fijo)
          .toList(),
      registrosTurno: porTurno.length,
      registrosEstado: porEstado.length,
    );
  }

  // --- interno -------------------------------------------------------------

  List<_Entrada> _entradasTurno(String estado, String turno) {
    return <_Entrada>[
      for (final sorteo in datos)
        if (sorteo.state == estado &&
            sorteo.draw == turno &&
            sorteo.fijos.isNotEmpty)
          _Entrada.deSorteo(sorteo),
    ];
  }

  List<_Entrada> _entradasEstado(String estado) {
    return <_Entrada>[
      for (final sorteo in datos)
        if (sorteo.state == estado && sorteo.fijos.isNotEmpty)
          _Entrada.deSorteo(sorteo),
    ];
  }

  ResultadoMetodo _buscar({
    required MetodoPrediccion metodo,
    required List<_Entrada> historico,
    required List<int> secuencia,
    required int tamanio,
    required String turnoObjetivo,
  }) {
    final minimo = tamanio * metodo.paso + 1;
    if (historico.length < minimo || secuencia.length < tamanio) {
      return ResultadoMetodo(
        metodo: metodo,
        tamanio: tamanio,
        entrada: secuencia,
        observaciones: 0,
        predicciones: const <PrediccionFijo>[],
        error: 'Sin datos suficientes',
      );
    }

    final invertida = secuencia.reversed.toList();

    final conteo = <int, int>{};
    final coincidencias = <Coincidencia>[];
    var total = 0;

    final maxInicio = historico.length - tamanio * metodo.paso - 1;
    for (var i = 0; i <= maxInicio; i++) {
      var coincide = true;
      for (var j = 0; j < tamanio; j++) {
        if (historico[i + j * metodo.paso].fijo != secuencia[j]) {
          coincide = false;
          break;
        }
      }
      if (!coincide) {
        coincide = true;
        for (var j = 0; j < tamanio; j++) {
          if (historico[i + j * metodo.paso].fijo != invertida[j]) {
            coincide = false;
            break;
          }
        }
      }
      if (!coincide) continue;

      final indicePrediccion = i + tamanio * metodo.paso;
      if (indicePrediccion >= historico.length) continue;

      final indicePeso = i + (tamanio - 1) * metodo.paso;
      final peso = _peso(historico[indicePeso].anio);
      final candidato = historico[indicePrediccion];
      if (secuencia.contains(candidato.fijo)) continue;

      final p = candidato.turno == turnoObjetivo ? peso + 1 : peso;
      conteo[candidato.fijo] = (conteo[candidato.fijo] ?? 0) + p;
      coincidencias.add(
        Coincidencia(
          fechaSecuencia: historico[indicePeso].fecha,
          fechaPredicha: candidato.fecha,
          fijo: candidato.fijo,
          peso: p,
        ),
      );
      total += p;
    }

    if (conteo.isEmpty) {
      return ResultadoMetodo(
        metodo: metodo,
        tamanio: tamanio,
        entrada: secuencia,
        observaciones: 0,
        predicciones: const <PrediccionFijo>[],
        error: 'Sin coincidencias',
      );
    }

    // Se conserva el orden de aparición para desempatar (igual que Python).
    final entradas = conteo.entries.toList();
    final orden = <int, int>{};
    for (var i = 0; i < entradas.length; i++) {
      orden[entradas[i].key] = i;
    }
    entradas.sort((a, b) {
      final cmp = b.value.compareTo(a.value);
      if (cmp != 0) return cmp;
      return (orden[a.key] ?? 0).compareTo(orden[b.key] ?? 0);
    });

      return ResultadoMetodo(
        metodo: metodo,
        tamanio: tamanio,
        entrada: secuencia,
        observaciones: total,
        predicciones: <PrediccionFijo>[
          for (final e in entradas)
            PrediccionFijo(
              fijo: e.key,
              frecuencia: e.value,
              confianza: total > 0 ? e.value / total * 100 : 0,
            ),
        ],
        coincidencias: coincidencias,
      );
  }

  static List<ConteoDigito> _conteoPorDigito(
    Map<int, int> acumulado,
    int Function(int) digito,
  ) {
    final conteo = <int, int>{};
    acumulado.forEach((fijo, frecuencia) {
      final d = digito(fijo);
      conteo[d] = (conteo[d] ?? 0) + frecuencia;
    });
    final lista = conteo.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });
    return <ConteoDigito>[
      for (final e in lista.take(3)) ConteoDigito(e.key, e.value),
    ];
  }

  /// Peso por antigüedad: los datos recientes valen más.
  static int _peso(int anio) {
    if (anio >= 2023) return 3;
    if (anio >= 2015) return 2;
    return 1;
  }
}

class _Entrada {
  const _Entrada({
    required this.fijo,
    required this.anio,
    required this.turno,
    required this.fecha,
    required this.orden,
  });

  factory _Entrada.deSorteo(Sorteo sorteo) => _Entrada(
        fijo: int.tryParse(sorteo.fijos.first) ?? 0,
        anio: sorteo.anio,
        turno: sorteo.draw,
        fecha: sorteo.date,
        orden: sorteo.orden,
      );

  final int fijo;
  final int anio;
  final String turno;
  final String fecha;
  final int orden;
}
