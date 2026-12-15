/// Motor económico de la jugada.
///
/// Todo lo que la app muestra en dinero sale de aquí. La cuenta central es
/// corta y conviene tenerla presente:
///
/// - Un fijo paga `p` por cada 1 jugado y tiene 1 posibilidad entre 100.
/// - Jugando `n` fijos con `m` por fijo, el costo es `n·m` y el premio si pega
///   es `m·p`.
/// - GANANCIA ESPERADA = (n/100)·m·p − n·m = n·m·(p/100 − 1).
///
/// El factor `n·m` se cancela al dividir por el costo, así que el ROI depende
/// **solo del pago**, nunca de cuántos fijos se jueguen:
///
///     ROI = p/100 − 1
///
/// Con el pago estándar de 80 el ROI es −20 % juegue 1 fijo o juegue 40. Lo que
/// cambia con `n` no es la esperanza sino la *forma* del resultado: cuántas
/// veces se pega y cuánto se cobra cuando se pega. Ese es el único dial real
/// del jugador, y es el que esta librería pone en números.
library;

/// Casillas del fijo: 00 a 99.
const int kCasillasFijo = 100;

/// Casillas de la centena: 000 a 999.
const int kCasillasCentena = 1000;

/// Pago habitual de la banca para el fijo (1 jugado devuelve 80).
const double kPagoFijoEstandar = 80;

/// Pago habitual de la banca para la centena (1 jugado devuelve 400).
const double kPagoCentenaEstandar = 400;

/// Por debajo de este pago el fijo pierde dinero a la larga.
const double kPagoNeutroFijo = 100;

/// Por debajo de este pago la centena pierde dinero a la larga.
const double kPagoNeutroCentena = 1000;

/// Texto con signo y un decimal: `+4.2 %`, `-20.0 %`.
String porcentajeConSigno(double valor) {
  final signo = valor >= 0 ? '+' : '−';
  return '$signo${valor.abs().toStringAsFixed(1)} %';
}

/// Dinero con dos decimales y separador de miles simple.
String dinero(double valor) {
  final negativo = valor < 0;
  final abs = valor.abs().toStringAsFixed(2);
  final partes = abs.split('.');
  final entero = partes.first;
  final buffer = StringBuffer();
  for (var i = 0; i < entero.length; i++) {
    if (i > 0 && (entero.length - i) % 3 == 0) buffer.write(',');
    buffer.write(entero[i]);
  }
  return '${negativo ? '−' : ''}\$$buffer.${partes.last}';
}

/// Lo que paga una banca por cada peso jugado.
///
/// `fijo` y `centena` son devoluciones totales (incluyen el peso jugado), que
/// es como se habla en la calle: "el fijo paga 80".
class PagoBanca {
  const PagoBanca({
    this.nombre = 'Banca',
    this.fijo = kPagoFijoEstandar,
    this.centena = kPagoCentenaEstandar,
  });

  final String nombre;
  final double fijo;
  final double centena;

  /// ROI del fijo con este pago: `p/100 − 1`.
  double get roiFijo => fijo / kCasillasFijo - 1;

  /// ROI de la centena con este pago: `p/1000 − 1`.
  double get roiCentena => centena / kCasillasCentena - 1;

  /// Probabilidad mínima por fijo para no perder: `1/p`.
  double get umbralFijo => 1 / fijo;

  /// Cuántos fijos se pueden jugar sin perder plata cuando se pega.
  int get coberturaMaximaRentable => (fijo - 1).floor();

  /// Cuántos fijos hacen falta para doblar el presupuesto al pegar.
  int get coberturaParaDoblar => (fijo / 2 - 1).floor();

  /// Pago a partir del cual el fijo deja de tener ventaja para la banca.
  static const double pagoNeutro = kPagoNeutroFijo;

  PagoBanca copyWith({String? nombre, double? fijo, double? centena}) =>
      PagoBanca(
        nombre: nombre ?? this.nombre,
        fijo: fijo ?? this.fijo,
        centena: centena ?? this.centena,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'nombre': nombre,
        'fijo': fijo,
        'centena': centena,
      };

  static PagoBanca? fromJson(Map<String, dynamic> json) {
    final fijo = json['fijo'];
    final centena = json['centena'];
    if (fijo is! num || centena is! num) return null;
    final f = fijo.toDouble();
    final c = centena.toDouble();
    if (f < 10 || f > 1000 || c < 10 || c > 10000) return null;
    return PagoBanca(
      nombre: json['nombre'] is String ? json['nombre'] as String : 'Banca',
      fijo: f,
      centena: c,
    );
  }

  @override
  String toString() => '$nombre (fijo $fijo · centena $centena)';
}

/// Una jugada concreta: cuántos fijos, cuánto por fijo y a qué pago.
class Jugada {
  const Jugada({
    required this.fijos,
    required this.montoPorFijo,
    required this.pago,
    this.casillas = kCasillasFijo,
    this.etiqueta = '',
  });

  /// Cantidad de casos que cubre la jugada (1 a 100, o 1 en la centena).
  final int fijos;

  /// Dinero sobre cada caso.
  final double montoPorFijo;

  /// Pago de la banca (devolución total por peso).
  final double pago;

  /// Casillas del juego: 100 para el fijo, 1000 para la centena.
  final int casillas;

  final String etiqueta;

  double get costo => fijos * montoPorFijo;

  /// Probabilidad de pegar en un sorteo.
  double get probabilidad => fijos / casillas;

  /// Lo que devuelve la banca si pega (incluye lo jugado).
  double get premio => montoPorFijo * pago;

  /// Ganancia neta si pega.
  double get netoSiPega => premio - costo;

  /// Pérdida si no pega (es todo el costo).
  double get perdidaSiFalla => -costo;

  /// Ganancia esperada por sorteo.
  double get esperanza => probabilidad * premio - costo;

  /// ROI por peso jugado. Con pago `p` es siempre `p/casillas − 1`.
  double get roi => pago / casillas - 1;

  /// Veces que se multiplica el costo cuando pega.
  double get multiplicador => costo == 0 ? 0 : premio / costo;

  /// Probabilidad por fijo que haría falta para estar en paz.
  double get umbral => 1 / pago;

  /// Diferencia entre la probabilidad real por fijo y el umbral.
  double get margen => 1 / kCasillasFijo - umbral;

  /// Fijos a partir de los cuales pegar ya no cubre ni el costo.
  static double puntoEquilibrio(double pago) => pago;

  bool get rentableSiPega => netoSiPega > 0;

  String get veredicto {
    if (roi >= 0) return 'neutral o favorable';
    if (roi >= -0.15) return 'pérdida moderada';
    if (roi >= -0.35) return 'pérdida alta';
    return 'pérdida severa';
  }
}

/// Una fila de la tabla de cobertura: mismo presupuesto, distinta cantidad de
/// fijos. Sirve para elegir la forma del resultado, no la esperanza.
class FilaCobertura {
  const FilaCobertura({
    required this.fijos,
    required this.montoPorFijo,
    required this.probabilidad,
    required this.netoSiPega,
    required this.multiplicador,
  });

  final int fijos;
  final double montoPorFijo;

  /// Probabilidad de pegar en el sorteo, en porcentaje.
  final double probabilidad;

  /// Ganancia neta si pega, con el presupuesto dado.
  final double netoSiPega;

  /// Veces el presupuesto que se recupera si pega.
  final double multiplicador;

  bool get cubreElCosto => netoSiPega >= 0;
}

/// Reparte un presupuesto fijo entre `n` fijos.
///
/// Con presupuesto `B` repartido en `n` fijos, pegar devuelve `B·p/n`. Por eso
/// bajar de `n = p` es la única forma de que pegar deje ganancia, y bajar de
/// `n = p/2` la única forma de doblar.
List<FilaCobertura> tablaCobertura({
  required double presupuesto,
  required double pago,
  int maximo = 100,
}) {
  final filas = <FilaCobertura>[];
  final tope = maximo.clamp(1, kCasillasFijo);
  for (var n = 1; n <= tope; n++) {
    final monto = presupuesto / n;
    final premio = monto * pago;
    filas.add(
      FilaCobertura(
        fijos: n,
        montoPorFijo: monto,
        probabilidad: n / kCasillasFijo * 100,
        netoSiPega: premio - presupuesto,
        multiplicador: presupuesto == 0 ? 0 : premio / presupuesto,
      ),
    );
  }
  return filas;
}

/// Tipos de jugada que existen en la calle, con su cobertura real.
enum TipoJugada {
  fijo('Fijo suelto', 1, 'Un solo fijo de 00 a 99.'),
  inverso('Fijo e inverso', 2, 'El fijo y su inverso (34 y 43).'),
  pareja('Serie de parejas', 10, '00, 11, 22 … 99.'),
  decena('Serie de decena', 10, 'Los 10 fijos que empiezan igual (30-39).'),
  terminal('Serie de terminal', 10, 'Los 10 fijos que terminan igual (03, 13…93).'),
  cuadrante('Cuadrante', 25, 'Los 25 fijos de un cuarto del tablero.'),
  centena('Centena completa', 1, 'El número de tres cifras. Paga 400.');

  const TipoJugada(this.nombre, this.fijos, this.descripcion);

  final String nombre;
  final int fijos;
  final String descripcion;

  /// Probabilidad de pegar en porcentaje.
  double get probabilidad => this == TipoJugada.centena
      ? 100 / kCasillasCentena
      : fijos / kCasillasFijo * 100;

  bool get esCentena => this == TipoJugada.centena;
}

/// Comparación de todos los tipos de jugada con un pago dado.
class ComparacionJugada {
  const ComparacionJugada({
    required this.tipo,
    required this.probabilidad,
    required this.netoSiPega,
    required this.roi,
  });

  final TipoJugada tipo;
  final double probabilidad;
  final double netoSiPega;

  /// ROI por peso jugado, en porcentaje (‑20 significa perder 20 %).
  final double roi;

  bool get conviene => roi > -25;
}

/// Devuelve, ordenados de mejor a peor ROI, todos los tipos de jugada.
///
/// Sirve para una sola cosa: ver de un golpe que la centena pierde tres veces
/// más por peso que el fijo, y que ninguna serie cambia el ROI.
List<ComparacionJugada> compararTipos({
  required PagoBanca pago,
  double monto = 1,
}) {
  final filas = <ComparacionJugada>[];
  for (final tipo in TipoJugada.values) {
    final esCentena = tipo.esCentena;
    final casillas = esCentena ? kCasillasCentena : kCasillasFijo;
    final pagoTipo = esCentena ? pago.centena : pago.fijo;

    // Casos ganadores del tipo: 1 en la centena, `fijos` en las de fijo.
    final casosGanadores = esCentena ? 1 : tipo.fijos;
    final costo = tipo.fijos * monto;
    final premio = monto * pagoTipo;
    final esperanza =
        casosGanadores / casillas * costo / tipo.fijos * pagoTipo - costo;

    filas.add(
      ComparacionJugada(
        tipo: tipo,
        probabilidad: tipo.probabilidad,
        netoSiPega: premio - costo,
        roi: costo == 0 ? 0 : esperanza / costo * 100,
      ),
    );
  }
  filas.sort((a, b) => b.roi.compareTo(a.roi));
  return filas;
}

/// Resultado de simular una banca durante muchos sorteos.
class ResultadoSimulacion {
  const ResultadoSimulacion({
    required this.repeticiones,
    required this.sorteos,
    required this.probRuina,
    required this.probGanancia,
    required this.mediaFinal,
    required this.medianaFinal,
    required this.percentil5,
    required this.percentil95,
    required this.sorteosMedianosHastaRuina,
  });

  final int repeticiones;
  final int sorteos;
  final double probRuina;
  final double probGanancia;
  final double mediaFinal;
  final double medianaFinal;
  final double percentil5;
  final double percentil95;
  final double sorteosMedianosHastaRuina;

  bool get quiebraProbable => probRuina > 0.5;
}

/// Generador reproducible: la simulación debe dar lo mismo en cada corrida.
class _Azar {
  _Azar(int semilla) : _estado = semilla == 0 ? 1 : semilla;
  int _estado;

  /// xorshift32: rápido y suficiente para una simulación de banca.
  int _siguiente() {
    var x = _estado;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _estado = x & 0xFFFFFFFF;
    return _estado;
  }

  /// Entero uniforme en `[0, tope)`.
  int hasta(int tope) => _siguiente() % tope;
}

/// Simula una banca jugando siempre la misma jugada.
///
/// Sirve para responder la única pregunta que importa antes de jugar:
/// ¿cuánto dura el dinero con este plan?
ResultadoSimulacion simularBanca({
  required double bancaInicial,
  required double montoPorFijo,
  required int fijos,
  required int sorteos,
  required double pago,
  int repeticiones = 2000,
  int semilla = 20260101,
}) {
  final azar = _Azar(semilla);
  final finales = <double>[];
  var ruinas = 0;
  var ganancias = 0;
  var sumaFinal = 0.0;
  final duraciones = <int>[];

  final costo = montoPorFijo * fijos;
  final premio = montoPorFijo * pago;

  for (var r = 0; r < repeticiones; r++) {
    var saldo = bancaInicial;
    var ruina = false;
    for (var s = 0; s < sorteos; s++) {
      if (saldo < costo) {
        ruina = true;
        duraciones.add(s);
        break;
      }
      saldo -= costo;
      if (azar.hasta(kCasillasFijo) < fijos) saldo += premio;
    }
    if (!ruina) duraciones.add(sorteos);
    finales.add(saldo);
    sumaFinal += saldo;
    if (saldo <= 0) {
      ruinas++;
    } else if (saldo > bancaInicial) {
      ganancias++;
    }
  }

  finales.sort();
  duraciones.sort();

  double percentil(List<double> ordenada, double p) {
    if (ordenada.isEmpty) return 0;
    final indice = ((ordenada.length - 1) * p).round().clamp(0, ordenada.length - 1);
    return ordenada[indice];
  }

  return ResultadoSimulacion(
    repeticiones: repeticiones,
    sorteos: sorteos,
    probRuina: repeticiones == 0 ? 0 : ruinas / repeticiones,
    probGanancia: repeticiones == 0 ? 0 : ganancias / repeticiones,
    mediaFinal: repeticiones == 0 ? 0 : sumaFinal / repeticiones,
    medianaFinal: percentil(finales, 0.5),
    percentil5: percentil(finales, 0.05),
    percentil95: percentil(finales, 0.95),
    sorteosMedianosHastaRuina: percentil(
      duraciones.map((d) => d.toDouble()).toList(),
      0.5,
    ),
  );
}

/// Cuántos sorteos aguanta una banca en el caso típico, sin simular.
///
/// La pérdida esperada por sorteo es `n·m·(1 − p/100)`. Con eso se estima
/// cuántos sorteos pasan hasta quedarse sin el colchón.
double sorteosEsperadosDeBanca({
  required double bancaInicial,
  required double montoPorFijo,
  required int fijos,
  required double pago,
}) {
  final perdidaPorSorteo = fijos * montoPorFijo * (1 - pago / kCasillasFijo);
  if (perdidaPorSorteo <= 0) return double.infinity;
  return bancaInicial / perdidaPorSorteo;
}

/// Plan concreto: qué jugar, cuánto cuesta y qué se puede esperar.
class PlanJugada {
  const PlanJugada({
    required this.jugada,
    required this.presupuesto,
    required this.netoSiPega,
    required this.esperanza,
    required this.roi,
    required this.avisos,
  });

  final Jugada jugada;
  final double presupuesto;
  final double netoSiPega;
  final double esperanza;
  final double roi;
  final List<String> avisos;

  double get probabilidad => jugada.probabilidad * 100;
  bool get sano => avisos.isEmpty;
}

/// Arma un plan y le cuelga los avisos que correspondan.
///
/// Los avisos no son moralina: son las tres formas conocidas de perder más de
/// lo necesario (pagar de menos, cubrir de más y jugar centena).
PlanJugada armarPlan({
  required int fijos,
  required double presupuesto,
  required PagoBanca pago,
  bool esCentena = false,
}) {
  final n = fijos.clamp(1, kCasillasFijo);
  final monto = presupuesto / n;
  final jugada = Jugada(
    fijos: esCentena ? 1 : n,
    montoPorFijo: esCentena ? presupuesto : monto,
    pago: esCentena ? pago.centena : pago.fijo,
    casillas: esCentena ? kCasillasCentena : kCasillasFijo,
  );

  final avisos = <String>[];
  if (esCentena) {
    avisos.add(
      'La centena paga ${pago.centena.toStringAsFixed(0)} con 1 caso entre '
      '1000: el ROI es ${porcentajeConSigno(pago.roiCentena * 100)}. '
      'El fijo con el mismo dinero pierde tres veces menos.',
    );
  } else {
    if (pago.fijo < kPagoFijoEstandar) {
      avisos.add(
        'Este pago (${pago.fijo.toStringAsFixed(0)}) está por debajo del '
        'estándar de 80: cada punto menos son 1 % más de pérdida.',
      );
    }
    if (n >= pago.fijo) {
      avisos.add(
        'Con $n fijos, pegar devuelve menos de lo jugado: el punto de '
        'equilibrio está en ${pago.fijo.toStringAsFixed(0)} fijos.',
      );
    } else if (n >= pago.fijo / 2) {
      avisos.add(
        'Con $n fijos, pegar no llega a doblar el presupuesto. Para doblar '
        'hay que bajar de ${pago.coberturaParaDoblar} fijos.',
      );
    }
  }

  return PlanJugada(
    jugada: jugada,
    presupuesto: presupuesto,
    netoSiPega: jugada.netoSiPega,
    esperanza: jugada.esperanza,
    roi: jugada.roi * 100,
    avisos: avisos,
  );
}

/// Reglas de juego que se sostienen con números, no con costumbre.
///
/// Cada una sale de la cuenta de arriba o de la auditoría del histórico.
const List<String> kReglasDeOro = <String>[
  'El ROI depende del pago, no del método: con pago 80 se pierde 20 % por '
      'peso, se juegue lo que se juegue.',
  'Cada punto de pago que consigas vale un punto de ROI. Cambiar de banca '
      'de 80 a 85 mejora la pérdida de 20 % a 15 %.',
  'La centena paga 400 con 1 caso entre 1000: pierde 60 % por peso, el triple '
      'que el fijo.',
  'Pequeñas coberturas pagan más cuando pegan; grandes coberturas pegan más '
      'seguido. La esperanza es la misma: elige por aguante, no por corazonada.',
  'Un fijo atrasado no está más cerca de salir: el sorteo no tiene memoria. '
      'La espera no cambia por haber esperado.',
  'El presupuesto por sorteo se fija antes de jugar y no se toca después de '
      'una racha mala.',
  'Mide tu ROI real cada 100 sorteos. Si se aparta más de 5 puntos del -20 %, '
      'lo que cambió fue el pago o la fuente de datos, no el método.',
];
