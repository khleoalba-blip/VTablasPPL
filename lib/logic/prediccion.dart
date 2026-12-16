import '../models/sorteo.dart';
import 'atrasos.dart';

/// Métodos de predicción de la app de referencia.
///
/// - `horario` (EH): mismo estado y turno, sorteos consecutivos.
/// - `estado`: todos los turnos del estado en orden cronológico.
/// - `arriba`: mismo turno, salto de 7 (misma fecha de la semana siguiente).
/// - `izquierdo` (LI): salto de 8.
/// - `derecho` (LD): salto de 6.
enum MetodoPrediccion {
  horario(
    'Por horario',
    'EH',
    1,
    'Sorteo anterior del mismo turno. Compara cada sorteo con el '
    'inmediatamente anterior de su propia columna.',
  ),
  estado(
    'Por estado',
    'EST',
    1,
    'Serie completa del estado, mezclando turnos. Compara cada sorteo con '
    'el anterior de la misma jornada, sin separar mañana, tarde y noche.',
  ),
  arriba(
    'Hacia arriba',
    'ARR',
    7,
    'Siete posiciones arriba en la columna del turno: el mismo día de la '
    'semana anterior.',
  ),
  izquierdo(
    'Lateral izquierdo',
    'LI',
    8,
    'Ocho posiciones arriba en la columna del turno.',
  ),
  derecho(
    'Lateral derecho',
    'LD',
    6,
    'Seis posiciones arriba en la columna del turno.',
  );

  const MetodoPrediccion(this.nombre, this.sigla, this.paso, this.descripcion);

  final String nombre;
  final String sigla;
  final int paso;

  /// Explicación completa del método, sin abreviar.
  final String descripcion;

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
    this.senales = const <String>[],
  });

  final int fijo;
  final int frecuencia;
  final double porcentaje;

  /// Señales del análisis híbrido: cuadrante, atraso, doble...
  final List<String> senales;

  bool get esDoble => fijo ~/ 10 == fijo % 10;

  String get etiqueta => fijo.toString().padLeft(2, '0');
}

class CuadranteInfo {
  const CuadranteInfo({
    required this.numero,
    required this.rango,
    required this.cantidad,
    required this.porcentaje,
  });

  final int numero;
  final String rango;
  final int cantidad;
  final double porcentaje;
}

class SerieActiva {
  const SerieActiva({
    required this.decena,
    required this.fijosEnTop,
    required this.peso,
    required this.enCuadrante,
  });

  final int decena;
  final int fijosEnTop;
  final int peso;
  final bool enCuadrante;

  String get rango => '${decena}0-${decena}9';
}

class AlertaPrediccion {
  const AlertaPrediccion({
    required this.tipo,
    required this.titulo,
    required this.detalle,
  });

  /// `serie`, `atraso` o `cuadrante`.
  final String tipo;
  final String titulo;
  final String detalle;
}

class PerfilDigito {
  const PerfilDigito(this.digito, this.perfil);

  final int digito;
  final PerfilAtraso perfil;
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
    required this.cuadrantes,
    required this.cuadranteDominante,
    required this.seriesActivas,
    required this.alertas,
    required this.decenasPerfil,
    required this.terminalesPerfil,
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

  /// Sorteos del turno y del estado disponibles para los métodos.
  final int registrosTurno;
  final int registrosEstado;

  /// Cuadrantes de los últimos 30 sorteos y cuál domina.
  final List<CuadranteInfo> cuadrantes;
  final int cuadranteDominante;

  /// Series (decenas) activas según el top 10 convergente.
  final List<SerieActiva> seriesActivas;

  /// Alertas generadas por series activas y atrasos fulminantes.
  final List<AlertaPrediccion> alertas;

  final List<PerfilDigito> decenasPerfil;
  final List<PerfilDigito> terminalesPerfil;

  bool get vacio => top.isEmpty;

  /// La única serie que muestra la app: la decena con más peso que además
  /// esté dentro del cuadrante dominante; si ninguna lo está, la de más peso.
  SerieActiva? get seriePrincipal {
    for (final serie in seriesActivas) {
      if (serie.enCuadrante) return serie;
    }
    return seriesActivas.isEmpty ? null : seriesActivas.first;
  }
}

/// Motor que ejecuta los cinco métodos con varias longitudes de secuencia y
/// suma sus frecuencias por fijo.
class MotorPrediccion {
  MotorPrediccion({required this.datos});

  final List<Sorteo> datos;

  static const List<int> tamaniosPorDefecto = <int>[4, 3, 2];

  /// Con la secuencia 1 (solo el ultimo fijo) aparecen muchisimas
  /// coincidencias: se usan las diez de mayor peso.
  static const int kMaximoSecuencia1 = 10;

  /// Longitudes a medir. La de 1 es opcional porque genera muchas mas
  /// coincidencias y arrastra el resultado hacia la frecuencia pura.
  static List<int> tamanios({bool conSecuencia1 = false}) =>
      conSecuencia1 ? <int>[4, 3, 2, 1] : tamaniosPorDefecto;

  /// Ventana del cuadrante dominante. 50 es la que mejor resultado
  /// dio en la simulacion: 29.9 % frente al 25 % esperado por azar.
  static const int ventanaCuadrantes = 50;

  Convergencia calcular({
    required String estado,
    required String turno,
    List<int> tamanios = tamaniosPorDefecto,
  }) {
    final porTurno = _entradasTurno(estado, turno);
    final porEstado = _entradasEstado(estado);

    final acumulado = <int, int>{};
    final resultados = <ResultadoMetodo>[];
    var total = 0;
    var combinaciones = 0;

    for (final metodo in MetodoPrediccion.values) {
      final lista = metodo.esPorEstado ? porEstado : porTurno;
      if (lista.isEmpty) continue;

      // Cada método toma su propia secuencia: los últimos valores de SU
      // columna, separados por su paso y terminando un paso antes del
      // sorteo objetivo.
      for (final tamanio in tamanios) {
        if (lista.length < tamanio * metodo.paso) continue;
        combinaciones++;

        final resultado = _buscar(
          metodo: metodo,
          historico: lista,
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


    // --- cuadrantes (últimos 30 sorteos) ---
    final ventana = porTurno.length > ventanaCuadrantes
        ? porTurno.sublist(porTurno.length - ventanaCuadrantes)
        : porTurno;
    final conteoQ = <int, int>{1: 0, 2: 0, 3: 0, 4: 0};
    for (final entrada in ventana) {
      final q = cuadranteDe(entrada.fijo);
      conteoQ[q] = (conteoQ[q] ?? 0) + 1;
    }
    final cuadrantes = <CuadranteInfo>[
      for (var q = 1; q <= 4; q++)
        CuadranteInfo(
          numero: q,
          rango: rangoCuadrante(q),
          cantidad: conteoQ[q] ?? 0,
          porcentaje: ventana.isEmpty
              ? 0
              : (conteoQ[q] ?? 0) / ventana.length * 100,
        ),
    ];
    var dominante = 1;
    for (final c in cuadrantes) {
      if (c.cantidad > (cuadrantes[dominante - 1].cantidad)) dominante = c.numero;
    }

    // --- saltos y atrasos por fijo ---
    final ultimoIndiceFijo = <int, int>{};
    final saltosFijo = <int, List<int>>{};
    for (var i = 0; i < porTurno.length; i++) {
      final fijo = porTurno[i].fijo;
      final previo = ultimoIndiceFijo[fijo];
      if (previo != null) {
        (saltosFijo[fijo] ??= <int>[]).add(i - previo);
      }
      ultimoIndiceFijo[fijo] = i;
    }

    final pesoTop = top.fold<int>(0, (suma, f) => suma + f.frecuencia);
    final topConSenales = <FijoConvergido>[
      for (final f in top)
        FijoConvergido(
          fijo: f.fijo,
          frecuencia: f.frecuencia,
          porcentaje: f.porcentaje,
          senales: _senalesFijo(
            f.fijo,
            saltosFijo[f.fijo] ?? const <int>[],
            porTurno.length - 1 - (ultimoIndiceFijo[f.fijo] ?? -1),
            dominante,
          ),
        ),
    ];

    // --- series activas (por decena) ---
    final porDecena = <int, List<int>>{};
    for (final f in top) {
      (porDecena[f.fijo ~/ 10] ??= <int>[]).add(f.frecuencia);
    }
    final series = <SerieActiva>[
      for (final entrada in porDecena.entries)
        if (entrada.value.length >= 2 ||
            (pesoTop > 0 &&
                entrada.value.reduce((a, b) => a + b) / pesoTop >= 0.2))
          SerieActiva(
            decena: entrada.key,
            fijosEnTop: entrada.value.length,
            peso: entrada.value.reduce((a, b) => a + b),
            enCuadrante: decenasEnCuadrante(dominante).contains(entrada.key),
          ),
    ]..sort((a, b) => b.peso.compareTo(a.peso));

    // --- perfiles de decena y terminal ---
    final decenasPerfil = _perfiles(porTurno, true);
    final terminalesPerfil = _perfiles(porTurno, false);

    // --- alertas ---
    // Una sola serie: la de más peso dentro del cuadrante dominante.
    SerieActiva? principal;
    for (final serie in series) {
      if (serie.enCuadrante) {
        principal = serie;
        break;
      }
    }
    principal ??= series.isEmpty ? null : series.first;

    final alertasSerie = <AlertaPrediccion>[
      if (principal != null)
        AlertaPrediccion(
          tipo: 'serie',
          titulo: 'Serie sugerida ${principal.rango}',
          detalle:
              '${principal.fijosEnTop} fijos del top 10 (peso ${principal.peso})'
              '${principal.enCuadrante ? ' · cuadrante Q$dominante' : ''}',
        ),
    ];

    final candidatosAtraso = <({AlertaPrediccion alerta, int atraso})>[
      for (final perfil in decenasPerfil)
        if (perfil.perfil.fulminante && perfil.perfil.percentil >= 75)
          (
            alerta: AlertaPrediccion(
              tipo: 'atraso',
              titulo: 'Posible salida fulminante · decena ${perfil.digito}',
              detalle: 'atraso ${perfil.perfil.atraso} · mediana '
                  '${perfil.perfil.mediana} · P80 ${perfil.perfil.p80}',
            ),
            atraso: perfil.perfil.atraso,
          ),
      for (final perfil in terminalesPerfil)
        if (perfil.perfil.fulminante && perfil.perfil.percentil >= 75)
          (
            alerta: AlertaPrediccion(
              tipo: 'atraso',
              titulo: 'Posible salida fulminante · terminal ${perfil.digito}',
              detalle: 'atraso ${perfil.perfil.atraso} · mediana '
                  '${perfil.perfil.mediana} · P80 ${perfil.perfil.p80}',
            ),
            atraso: perfil.perfil.atraso,
          ),
    ]..sort((a, b) => b.atraso.compareTo(a.atraso));

    final alertas = <AlertaPrediccion>[
      ...alertasSerie,
      for (final candidato in candidatosAtraso.take(2)) candidato.alerta,
    ];

    final decenas = _conteoPorDigito(acumulado, (fijo) => fijo ~/ 10);
    final terminales = _conteoPorDigito(acumulado, (fijo) => fijo % 10);

    return Convergencia(
      top: topConSenales,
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
      cuadrantes: cuadrantes,
      cuadranteDominante: dominante,
      seriesActivas: series,
      alertas: alertas,
      decenasPerfil: decenasPerfil,
      terminalesPerfil: terminalesPerfil,
    );
  }

  // --- interno -------------------------------------------------------------


  static int cuadranteDe(int fijo) {
    if (fijo <= 24) return 1;
    if (fijo <= 49) return 2;
    if (fijo <= 74) return 3;
    return 4;
  }

  static String rangoCuadrante(int q) {
    switch (q) {
      case 1:
        return '00-24';
      case 2:
        return '25-49';
      case 3:
        return '50-74';
      default:
        return '75-99';
    }
  }

  /// Decenas cuyos 10 fijos caen por completo dentro del cuadrante.
  static List<int> decenasEnCuadrante(int q) {
    switch (q) {
      case 1:
        return <int>[0, 1];
      case 2:
        return <int>[3, 4];
      case 3:
        return <int>[5, 6];
      default:
        return <int>[8, 9];
    }
  }

  static List<String> _senalesFijo(
    int fijo,
    List<int> saltos,
    int atraso,
    int dominante,
  ) {
    final senales = <String>[];
    final q = cuadranteDe(fijo);
    if (q == dominante) senales.add('Q$q');

    final perfil = calcularPerfilAtraso(saltos, atraso);
    if (perfil.vencido) {
      senales.add('VENCIDO');
    } else if (perfil.fulminante) {
      senales.add('FULMINANTE');
    } else if (atraso >= perfil.mediana) {
      senales.add('MADURO');
    }
    if (fijo ~/ 10 == fijo % 10) senales.add('DOBLE');
    return senales;
  }

  static List<PerfilDigito> _perfiles(List<_Entrada> serie, bool decena) {
    final saltos = <int, List<int>>{};
    final ultimo = <int, int>{};
    for (var i = 0; i < serie.length; i++) {
      final digito = decena ? serie[i].fijo ~/ 10 : serie[i].fijo % 10;
      final previo = ultimo[digito];
      if (previo != null) {
        (saltos[digito] ??= <int>[]).add(i - previo);
      }
      ultimo[digito] = i;
    }

    return <PerfilDigito>[
      for (var d = 0; d <= 9; d++)
        PerfilDigito(
          d,
          calcularPerfilAtraso(
            saltos[d] ?? const <int>[],
            serie.length - 1 - (ultimo[d] ?? -1),
          ),
        ),
    ];
  }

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
    required int tamanio,
    required String turnoObjetivo,
  }) {
    if (historico.length < tamanio * metodo.paso) {
      return ResultadoMetodo(
        metodo: metodo,
        tamanio: tamanio,
        entrada: const <int>[],
        observaciones: 0,
        predicciones: const <PrediccionFijo>[],
        error: 'Sin datos suficientes',
      );
    }

    // Secuencia propia del método: últimas `tamanio` posiciones separadas por
    // su paso, terminando un paso antes del sorteo objetivo.
    final secuencia = <int>[
      for (var j = 0; j < tamanio; j++)
        historico[historico.length - (tamanio - j) * metodo.paso].fijo,
    ];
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

      // Con secuencia 1 el conteo puede tener decenas de fijos: se usan los
      // diez primeros, que ya vienen ordenados por peso.
      final recortadas = tamanio == 1
          ? entradas.take(MotorPrediccion.kMaximoSecuencia1).toList()
          : entradas;

      return ResultadoMetodo(
        metodo: metodo,
        tamanio: tamanio,
        entrada: secuencia,
        observaciones: total,
        predicciones: <PrediccionFijo>[
          for (final e in recortadas)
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
