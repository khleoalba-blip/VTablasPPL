/// Backtest walk-forward sobre el histórico real.
///
/// Cada medición corta el historial en un sorteo, calcula la predicción con lo
/// que se sabía **hasta ese momento** y la compara con el resultado que vino
/// después. No hay datos del futuro en ninguna cuenta.
///
/// El motor viejo recorría el historial completo por cada corte: O(n²). Aquí
/// las secuencias se indexan una vez y cada consulta es una búsqueda en mapa,
/// así que se puede medir todo el archivo (decenas de miles de sorteos) en
/// lugar de unos cientos de cortes. Más muestra es la diferencia entre un
/// número y un número que significa algo.
library;

import '../models/sorteo.dart';
import 'auditoria.dart';
import 'economia.dart';
import 'prediccion.dart';

/// Serie cronológica de fijos de un estado y turno.
class SerieFijos {
  SerieFijos({
    required this.estado,
    required this.turno,
    required this.fijos,
    required this.anios,
    required this.ordenes,
    required this.turnos,
  });

  final String estado;
  final String turno;
  final List<int> fijos;
  final List<int> anios;
  final List<int> ordenes;
  final List<String> turnos;

  int get longitud => fijos.length;

  String get etiqueta => '$estado $turno';
}

/// Agrupa los sorteos en series por estado y turno, en orden cronológico.
List<SerieFijos> construirSeries(List<Sorteo> datos, {bool porEstado = false}) {
  final grupos = <String, List<Sorteo>>{};
  for (final sorteo in datos) {
    if (sorteo.fijos.isEmpty) continue;
    final clave = porEstado ? sorteo.state : '${sorteo.state}_${sorteo.draw}';
    (grupos[clave] ??= <Sorteo>[]).add(sorteo);
  }

  final series = <SerieFijos>[];
  for (final entrada in grupos.entries) {
    final lista = entrada.value
      ..sort((a, b) => a.orden.compareTo(b.orden));
    final fijos = <int>[];
    final anios = <int>[];
    final ordenes = <int>[];
    final turnos = <String>[];
    for (final sorteo in lista) {
      final fijo = int.tryParse(sorteo.fijos.first);
      if (fijo == null) continue;
      fijos.add(fijo);
      anios.add(sorteo.anio);
      ordenes.add(sorteo.orden);
      turnos.add(sorteo.draw);
    }
    if (fijos.length < 3) continue;
    final partes = entrada.key.split('_');
    series.add(
      SerieFijos(
        estado: partes.first,
        turno: partes.length > 1 ? partes[1] : '*',
        fijos: fijos,
        anios: anios,
        ordenes: ordenes,
        turnos: turnos,
      ),
    );
  }
  series.sort((a, b) => a.etiqueta.compareTo(b.etiqueta));
  return series;
}

/// Índice de secuencias: dada una tira de fijos, devuelve las posiciones donde
/// aparece. Se arma una vez por serie y por (paso, tamaño).
class IndiceSecuencias {
  IndiceSecuencias(this.fijos);

  final List<int> fijos;
  final Map<int, Map<int, List<int>>> _mapas = <int, Map<int, List<int>>>{};

  int _clave(int paso, int tamano) => paso * 10 + tamano;

  Map<int, List<int>> _mapa(int paso, int tamano) {
    final clave = _clave(paso, tamano);
    final cache = _mapas[clave];
    if (cache != null) return cache;

    final mapa = <int, List<int>>{};
    final ultimo = fijos.length - (tamano - 1) * paso;
    for (var i = 0; i < ultimo; i++) {
      var claveSecuencia = 0;
      var factor = 1;
      for (var j = 0; j < tamano; j++) {
        claveSecuencia += fijos[i + j * paso] * factor;
        factor *= 100;
      }
      (mapa[claveSecuencia] ??= <int>[]).add(i);
    }
    _mapas[clave] = mapa;
    return mapa;
  }

  /// Posiciones donde empieza `secuencia` con el paso dado.
  List<int> buscar(int paso, List<int> secuencia) {
    var clave = 0;
    var factor = 1;
    for (final fijo in secuencia) {
      clave += fijo * factor;
      factor *= 100;
    }
    return _mapa(paso, secuencia.length)[clave] ?? const <int>[];
  }
}

/// Peso por antigüedad, igual que en el motor de predicción.
int pesoAnio(int anio) {
  if (anio >= 2023) return 3;
  if (anio >= 2015) return 2;
  return 1;
}

/// Predicción de un método en un corte `t` (solo datos anteriores a `t`).
class PrediccionCorte {
  const PrediccionCorte({
    required this.secuencia,
    required this.pesos,
    required this.coincidencias,
    required this.total,
  });

  final List<int> secuencia;

  /// fijo → peso acumulado.
  final Map<int, int> pesos;
  final int coincidencias;
  final int total;

  List<int> get ranking {
    // Desempate estable por orden de aparición, igual que el motor original:
    // los mapas de Dart conservan el orden de inserción.
    final entradas = pesos.entries.toList();
    final posicion = <int, int>{
      for (var i = 0; i < entradas.length; i++) entradas[i].key: i,
    };
    entradas.sort((a, b) {
      final cmp = b.value.compareTo(a.value);
      if (cmp != 0) return cmp;
      return (posicion[a.key] ?? 0).compareTo(posicion[b.key] ?? 0);
    });
    return <int>[for (final e in entradas) e.key];
  }

  bool get vacio => pesos.isEmpty;
}

/// Calcula la predicción de un método con la lógica del motor actual, pero
/// leyendo solo `historial[0..t)`.
PrediccionCorte predecirEnCorte({
  required IndiceSecuencias indice,
  required SerieFijos serie,
  required int t,
  required int paso,
  required int tamano,
  required String turnoObjetivo,
}) {
  if (t < tamano * paso) {
    return const PrediccionCorte(
      secuencia: <int>[],
      pesos: <int, int>{},
      coincidencias: 0,
      total: 0,
    );
  }

  final fijos = serie.fijos;
  final secuencia = <int>[
    for (var j = 0; j < tamano; j++) fijos[t - (tamano - j) * paso],
  ];
  final invertida = secuencia.reversed.toList();

  final candidatas = <int>{};
  candidatas.addAll(indice.buscar(paso, secuencia));
  candidatas.addAll(indice.buscar(paso, invertida));
  final ordenadas = candidatas.toList()..sort();

  final pesos = <int, int>{};
  var coincidencias = 0;
  var total = 0;
  final limite = t - tamano * paso;

  for (final inicio in ordenadas) {
    if (inicio > limite) break;

    var coincide = true;
    for (var j = 0; j < tamano; j++) {
      if (fijos[inicio + j * paso] != secuencia[j]) {
        coincide = false;
        break;
      }
    }
    if (!coincide) {
      coincide = true;
      for (var j = 0; j < tamano; j++) {
        if (fijos[inicio + j * paso] != invertida[j]) {
          coincide = false;
          break;
        }
      }
    }
    if (!coincide) continue;

    final indicePrediccion = inicio + tamano * paso;
    if (indicePrediccion >= t) continue;
    final candidato = fijos[indicePrediccion];
    if (secuencia.contains(candidato)) continue;

    final indicePeso = inicio + (tamano - 1) * paso;
    final peso = pesoAnio(serie.anios[indicePeso]);
    final refuerzo = serie.turnos[indicePrediccion] == turnoObjetivo ? peso + 1 : peso;
    pesos[candidato] = (pesos[candidato] ?? 0) + refuerzo;
    coincidencias++;
    total += refuerzo;
  }

  return PrediccionCorte(
    secuencia: secuencia,
    pesos: pesos,
    coincidencias: coincidencias,
    total: total,
  );
}

/// Resultado medido de un método.
///
/// Cuidado con la interpretación de `top3` y `top10`: el motor no siempre
/// devuelve diez candidatos (con una o dos coincidencias devuelve uno o dos).
/// Comparar 1,7 % contra 10 % sería comparar contra una lista que no existe.
/// Por eso el azar se calcula con `min(k, candidatos)` promedio: es lo que
/// acertaría alguien eligiendo al azar dentro de la misma lista.
class MedidaMetodo {
  const MedidaMetodo({
    required this.sigla,
    required this.nombre,
    required this.sorteos,
    required this.top1,
    required this.top3,
    required this.top10,
    required this.jugados3,
    required this.jugados10,
    required this.coincidenciasPromedio,
  });

  final String sigla;
  final String nombre;
  final int sorteos;
  final int top1;
  final int top3;
  final int top10;

  /// Suma de `min(k, candidatos)` en cada corte: los fijos que de verdad se
  /// habrían jugado al pedir los k primeros.
  final int jugados3;
  final int jugados10;

  final double coincidenciasPromedio;

  double get tasaTop1 => sorteos == 0 ? 0 : top1 / sorteos * 100;
  double get tasaTop3 => sorteos == 0 ? 0 : top3 / sorteos * 100;
  double get tasaTop10 => sorteos == 0 ? 0 : top10 / sorteos * 100;

  /// Candidatos promedio que devuelve el método en cada corte.
  double get candidatosPromedio => sorteos == 0 ? 0 : jugados10 / sorteos;

  /// Azar con una sola jugada: siempre 1 de 100.
  double get azarTop1 => 1;

  /// Azar jugando la lista real que devolvió el método.
  double get azarTop3 => sorteos == 0 ? 0 : jugados3 / sorteos;
  double get azarTop10 => sorteos == 0 ? 0 : jugados10 / sorteos;

  double get zTop1 => zDeTasa(top1, sorteos, 0.01);
  double get zTop3 => zDeTasa(top3, sorteos, azarTop3 / 100);
  double get zTop10 => zDeTasa(top10, sorteos, azarTop10 / 100);

  double get pTop1 => pValorTasa(top1, sorteos, 0.01);

  /// ROI jugando los k primeros fijos, a un peso por fijo.
  double roiTop(int k, double pago) {
    if (sorteos == 0) return 0;
    final aciertos = k == 1 ? top1 : (k == 3 ? top3 : top10);
    final jugados = k == 1 ? sorteos : (k == 3 ? jugados3 : jugados10);
    if (jugados == 0) return 0;
    return (aciertos * pago - jugados) / jugados * 100;
  }

  bool get superaElAzar => zTop1 > 2 && pTop1 < 0.05;
}

/// Configuración de una corrida de backtest.
class ConfiguracionBacktest {
  const ConfiguracionBacktest({
    this.calentamiento = 300,
    this.pago = kPagoFijoEstandar,
    this.ventanaCuadrante = 50,
  });

  final int calentamiento;
  final double pago;
  final int ventanaCuadrante;
}

/// Mide los cinco métodos del motor sobre todo el histórico.
///
/// Cada método se mide contra el próximo sorteo de *su propia* serie: es la
/// única forma de que la comparación tenga sentido. El método «por estado»
/// usa la serie del estado completo, así que su objetivo es el próximo sorteo
/// de ese estado, sea del turno que sea.
List<MedidaMetodo> medirMetodos(
  List<SerieFijos> seriesTurno,
  List<SerieFijos> seriesEstado, {
  ConfiguracionBacktest config = const ConfiguracionBacktest(),
}) {
  final acumulado = <String, List<int>>{}; // sigla → [sorteos, t1, t3, t10, jug3, jug10, coinc]
  for (final metodo in MetodoPrediccion.values) {
    acumulado[metodo.sigla] = <int>[0, 0, 0, 0, 0, 0, 0];
  }

  void medirSerie(SerieFijos serie, {required String? soloMetodo}) {
    final indice = IndiceSecuencias(serie.fijos);
    final desde = config.calentamiento;
    for (var t = desde; t < serie.longitud; t++) {
      final real = serie.fijos[t];
      for (final metodo in MetodoPrediccion.values) {
        if (soloMetodo != null && metodo.sigla != soloMetodo) continue;
        if (soloMetodo == null && metodo.esPorEstado) continue;
        for (final tamano in MotorPrediccion.tamaniosPorDefecto) {
          final pred = predecirEnCorte(
            indice: indice,
            serie: serie,
            t: t,
            paso: metodo.paso,
            tamano: tamano,
            turnoObjetivo: serie.turno,
          );
          if (pred.vacio) continue;
          final ranking = pred.ranking;
          final posicion = ranking.indexOf(real);
          final fila = acumulado[metodo.sigla]!;
          fila[0]++;
          if (posicion == 0) fila[1]++;
          if (posicion >= 0 && posicion < 3) fila[2]++;
          if (posicion >= 0 && posicion < 10) fila[3]++;
          // Fijos que se habrían jugado con la lista real, no con diez
          // supuestos: si el método devuelve dos candidatos, se jugaron dos.
          fila[4] += ranking.length < 3 ? ranking.length : 3;
          fila[5] += ranking.length < 10 ? ranking.length : 10;
          fila[6] += pred.coincidencias;
        }
      }
    }
  }

  for (final serie in seriesTurno) {
    medirSerie(serie, soloMetodo: null);
  }
  for (final serie in seriesEstado) {
    medirSerie(serie, soloMetodo: 'EST');
  }

  return <MedidaMetodo>[
    for (final metodo in MetodoPrediccion.values)
      MedidaMetodo(
        sigla: metodo.sigla,
        nombre: metodo.nombre,
        sorteos: acumulado[metodo.sigla]![0],
        top1: acumulado[metodo.sigla]![1],
        top3: acumulado[metodo.sigla]![2],
        top10: acumulado[metodo.sigla]![3],
        jugados3: acumulado[metodo.sigla]![4],
        jugados10: acumulado[metodo.sigla]![5],
        coincidenciasPromedio: acumulado[metodo.sigla]![0] == 0
            ? 0
            : acumulado[metodo.sigla]![6] / acumulado[metodo.sigla]![0],
      ),
  ];
}

/// Resultado medido de una estrategia de cobertura.
class MedidaEstrategia {
  const MedidaEstrategia({
    required this.nombre,
    required this.descripcion,
    required this.sorteos,
    required this.cobertura,
    required this.aciertos,
    required this.pago,
  });

  final String nombre;
  final String descripcion;
  final int sorteos;

  /// Fijos jugados por sorteo (promedio).
  final double cobertura;
  final int aciertos;
  final double pago;

  double get tasa => sorteos == 0 ? 0 : aciertos / sorteos * 100;
  double get azar => cobertura;
  double get z => zDeTasa(aciertos, sorteos, cobertura / 100);
  double get p => pValorTasa(aciertos, sorteos, cobertura / 100);

  double get roi {
    final costo = sorteos * cobertura;
    if (costo == 0) return 0;
    return (aciertos * pago - costo) / costo * 100;
  }

  double get sobrerrendimiento => tasa - azar;

  bool get superaElAzar => z > 2 && p < 0.05;
}

/// Estrategias de cobertura clásicas, medidas fuera de muestra.
List<MedidaEstrategia> medirEstrategias(
  List<SerieFijos> series, {
  ConfiguracionBacktest config = const ConfiguracionBacktest(),
}) {
  final definiciones = <_Definicion>[
    _Definicion(
      nombre: 'Cuadrante dominante (50)',
      descripcion: 'Los 25 fijos del cuadrante que más salió en los últimos '
          '${config.ventanaCuadrante} sorteos.',
      fijos: (hist, t) => _cuadranteDominante(hist, t, config.ventanaCuadrante),
    ),
    _Definicion(
      nombre: 'Cuadrante dominante (30)',
      descripcion: 'Igual que el anterior con ventana de 30.',
      fijos: (hist, t) => _cuadranteDominante(hist, t, 30),
    ),
    _Definicion(
      nombre: 'Decena caliente (30)',
      descripcion: 'Los 10 fijos de la decena más salida en 30 sorteos.',
      fijos: (hist, t) => _decenaExtrema(hist, t, 30, caliente: true),
    ),
    _Definicion(
      nombre: 'Decena fría (30)',
      descripcion: 'Los 10 fijos de la decena menos salida en 30 sorteos.',
      fijos: (hist, t) => _decenaExtrema(hist, t, 30, caliente: false),
    ),
    _Definicion(
      nombre: '10 más atrasados',
      descripcion: 'Los 10 fijos con más sorteos sin salir.',
      fijos: (hist, t) => _atrasados(hist, t, 10),
    ),
    _Definicion(
      nombre: '5 más atrasados',
      descripcion: 'Los 5 fijos con más sorteos sin salir.',
      fijos: (hist, t) => _atrasados(hist, t, 5),
    ),
    _Definicion(
      nombre: '10 más salidos (30)',
      descripcion: 'Los 10 fijos más repetidos en los últimos 30 sorteos.',
      fijos: (hist, t) => _masSalidos(hist, t, 30, 10),
    ),
    _Definicion(
      nombre: '10 más salidos (100)',
      descripcion: 'Los 10 fijos más repetidos en los últimos 100 sorteos.',
      fijos: (hist, t) => _masSalidos(hist, t, 100, 10),
    ),
    _Definicion(
      nombre: 'Solo dobles',
      descripcion: '00, 11, 22, 33, 44, 55, 66, 77, 88 y 99.',
      fijos: (hist, t) => <int>[for (var d = 0; d < 10; d++) d * 11],
    ),
    _Definicion(
      nombre: 'Un fijo al azar',
      descripcion: 'Cobertura mínima determinista: el fijo del sorteo anterior.',
      fijos: (hist, t) => <int>[hist[t - 1]],
    ),
  ];

  final salida = <MedidaEstrategia>[];
  for (final definicion in definiciones) {
    var sorteos = 0;
    var aciertos = 0;
    var fijosJugados = 0;
    for (final serie in series) {
      final hist = serie.fijos;
      for (var t = config.calentamiento; t < hist.length; t++) {
        final elegidos = definicion.fijos(hist, t);
        if (elegidos.isEmpty) continue;
        sorteos++;
        fijosJugados += elegidos.length;
        if (elegidos.contains(hist[t])) aciertos++;
      }
    }
    salida.add(
      MedidaEstrategia(
        nombre: definicion.nombre,
        descripcion: definicion.descripcion,
        sorteos: sorteos,
        cobertura: sorteos == 0 ? 0 : fijosJugados / sorteos,
        aciertos: aciertos,
        pago: config.pago,
      ),
    );
  }
  return salida;
}

typedef _SelectorFijos = List<int> Function(List<int> hist, int t);

class _Definicion {
  const _Definicion({
    required this.nombre,
    required this.descripcion,
    required this.fijos,
  });

  final String nombre;
  final String descripcion;
  final _SelectorFijos fijos;
}

List<int> _cuadranteDominante(List<int> hist, int t, int ventana) {
  final desde = t - ventana < 0 ? 0 : t - ventana;
  final conteo = List<int>.filled(4, 0);
  for (var i = desde; i < t; i++) {
    conteo[(hist[i] ~/ 25).clamp(0, 3)]++;
  }
  var mejor = 0;
  for (var q = 1; q < 4; q++) {
    if (conteo[q] > conteo[mejor]) mejor = q;
  }
  return <int>[for (var f = mejor * 25; f < mejor * 25 + 25; f++) f];
}

List<int> _decenaExtrema(List<int> hist, int t, int ventana, {required bool caliente}) {
  final desde = t - ventana < 0 ? 0 : t - ventana;
  final conteo = List<int>.filled(10, 0);
  for (var i = desde; i < t; i++) {
    conteo[hist[i] ~/ 10]++;
  }
  var elegida = 0;
  for (var d = 1; d < 10; d++) {
    if (caliente ? conteo[d] > conteo[elegida] : conteo[d] < conteo[elegida]) {
      elegida = d;
    }
  }
  return <int>[for (var f = elegida * 10; f < elegida * 10 + 10; f++) f];
}

List<int> _atrasados(List<int> hist, int t, int cantidad) {
  final ultimo = List<int>.filled(100, -1);
  for (var i = 0; i < t; i++) {
    ultimo[hist[i]] = i;
  }
  final orden = List<int>.generate(100, (f) => f)
    ..sort((a, b) {
      final cmp = ultimo[a].compareTo(ultimo[b]);
      return cmp != 0 ? cmp : a.compareTo(b);
    });
  return orden.take(cantidad).toList();
}

List<int> _masSalidos(List<int> hist, int t, int ventana, int cantidad) {
  final desde = t - ventana < 0 ? 0 : t - ventana;
  final conteo = List<int>.filled(100, 0);
  for (var i = desde; i < t; i++) {
    conteo[hist[i]]++;
  }
  final orden = List<int>.generate(100, (f) => f)
    ..sort((a, b) {
      final cmp = conteo[b].compareTo(conteo[a]);
      return cmp != 0 ? cmp : a.compareTo(b);
    });
  return orden.take(cantidad).toList();
}

/// Todo lo medido en una sola corrida.
class ResultadoAuditoria {
  const ResultadoAuditoria({
    required this.metodos,
    required this.estrategias,
    required this.sorteos,
    required this.pago,
  });

  final List<MedidaMetodo> metodos;
  final List<MedidaEstrategia> estrategias;
  final int sorteos;
  final double pago;

  /// Mejor estrategia por ROI (todas van a dar parecido: el pago manda).
  MedidaEstrategia? get mejorEstrategia {
    if (estrategias.isEmpty) return null;
    return estrategias.reduce((a, b) => a.roi >= b.roi ? a : b);
  }

  /// `true` si ninguna estrategia ni método supera el azar de forma
  /// estadísticamente significativa.
  bool get nadaSuperaElAzar =>
      !estrategias.any((e) => e.superaElAzar) && !metodos.any((m) => m.superaElAzar);

  String get veredicto {
    if (nadaSuperaElAzar) {
      return 'Ninguna de las ${estrategias.length} estrategias ni de los '
          '${metodos.length} métodos supera el azar con significación '
          'estadística en $sorteos sorteos.';
    }
    return 'Hay al menos una jugada que supera el azar. Antes de usarla, '
        'compruébala en un período distinto: es lo que distingue una ventaja '
        'de una casualidad.';
  }
}

/// Corre la auditoría completa: métodos y estrategias.
ResultadoAuditoria ejecutarAuditoria(
  List<Sorteo> datos, {
  ConfiguracionBacktest config = const ConfiguracionBacktest(),
}) {
  final seriesTurno = construirSeries(datos);
  final seriesEstado = construirSeries(datos, porEstado: true);
  final metodos = medirMetodos(seriesTurno, seriesEstado, config: config);
  final estrategias = medirEstrategias(seriesTurno, config: config);
  return ResultadoAuditoria(
    metodos: metodos,
    estrategias: estrategias,
    sorteos: seriesTurno.fold<int>(0, (a, s) => a + s.longitud),
    pago: config.pago,
  );
}
