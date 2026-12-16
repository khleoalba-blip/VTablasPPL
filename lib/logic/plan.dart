/// Optimizador de estrategia: la mejor forma de intentar llegar a una meta.
///
/// La predicción no puede cambiar el sorteo, pero la **cobertura** sí cambia la
/// probabilidad de llegar a un objetivo con un capital dado. Y ese problema
/// tiene solución exacta, no estimación.
///
/// # La cota que no se puede cruzar
///
/// Jugar fijos con pago menor que 100 es una supermartingala: en promedio, el
/// capital baja. Por el teorema de parada opcional, para cualquier estrategia
/// de apuestas y cualquier meta `T` mayor que el capital `C`:
///
///     P(llegar a T) ≤ C / T
///
/// Esa cota es dura: vale para cualquier método de predicción, cualquier
/// cobertura y cualquier cantidad de sorteos. Con 100 de capital y meta 1.000,
/// nadie puede pasar del 10 %, ni con el mejor motor del mundo.
///
/// # Cuánto de esa cota se puede cobrar
///
/// La forma de acercarse es concentrar el capital en **un solo tiro** con la
/// cobertura más grande que todavía alcance la meta:
///
///     n* = ⌊p · C / T⌋        P(llegar) = n* / 100 ≈ (C/T) · (p/100)
///
/// El factor `p/100` es la comisión de la banca cobrada como impuesto sobre la
/// probabilidad de éxito. Con pago 80 se cobra el 20 % de la probabilidad; con
/// pago 95, el 5 %. Con pago 100 la comisión es cero y la cota se alcanza
/// exactamente: la probabilidad es `C/T`. La igualdad es aproximada porque la cobertura es entera:
/// no se pueden jugar 4,375 fijos. La diferencia nunca llega a un punto. Repartir
/// el capital en muchos tiros pequeños no mejora la cota: la empeora, porque
/// cada tiro vuelve a pagar la comisión y además hace falta acertar varias
/// veces.
///
/// Todo esto se verifica por simulación en `test/plan_test.dart`.
library;

import 'economia.dart';

/// Techo de probabilidad para llegar de `capital` a `meta`.
///
/// `cota` es el máximo teórico (capital/meta) y `real` es lo que se consigue
/// con la mejor cobertura posible.
class TechoMeta {
  const TechoMeta({
    required this.capital,
    required this.meta,
    required this.pago,
    required this.fijos,
    required this.probabilidad,
    required this.cota,
    required this.yaLlegaste,
  });

  final double capital;
  final double meta;
  final double pago;

  /// Cobertura óptima: fijos que hay que jugar en un solo tiro.
  final int fijos;

  /// Probabilidad de llegar a la meta con esa cobertura, en porcentaje.
  final double probabilidad;

  /// Cota teórica (capital/meta), en porcentaje.
  final double cota;

  /// `true` cuando el capital ya alcanza la meta: no hay nada que jugar.
  final bool yaLlegaste;

  /// Comisión de la banca cobrada sobre la probabilidad: `1 − p/100`.
  double get comision => 1 - pago / kCasillasFijo;

  /// Puntos de probabilidad que se pierden por la comisión.
  double get perdidoPorComision => cota - probabilidad;

  /// Probabilidad ideal sin redondear la cobertura: `cota · p/100`.
  ///
  /// La cobertura es entera, así que la probabilidad real es este valor
  /// truncado a la baja. La diferencia nunca llega a un punto porcentual.
  double get probabilidadIdeal => cota * pago / kCasillasFijo;

  /// Puntos que se pierden solo por tener que jugar fijos enteros.
  double get perdidoPorRedondeo => probabilidadIdeal - probabilidad;

  /// Dinero por fijo si se juega todo el capital en un tiro.
  double get montoPorFijo => fijos == 0 ? 0 : capital / fijos;

  /// Lo que devuelve la banca si pega.
  double get premio => montoPorFijo * pago;

  /// `true` cuando la cobertura óptima alcanza la meta con un solo acierto.
  bool get alcanzaDeUnTiro => premio >= meta;
}

/// Calcula la mejor cobertura para intentar llegar a `meta` con `capital`.
///
/// Devuelve la cobertura `n*` que maximiza la probabilidad de llegar en un solo
/// tiro, junto con la cota teórica para poder comparar.
TechoMeta techoParaMeta({
  required double capital,
  required double meta,
  required double pago,
  int maximo = kCasillasFijo,
}) {
  if (capital <= 0) {
    return TechoMeta(
      capital: capital,
      meta: meta,
      pago: pago,
      fijos: 0,
      probabilidad: 0,
      cota: 0,
      yaLlegaste: false,
    );
  }
  if (meta <= capital) {
    return TechoMeta(
      capital: capital,
      meta: meta,
      pago: pago,
      fijos: 0,
      probabilidad: 100,
      cota: 100,
      yaLlegaste: true,
    );
  }

  final cotaBruta = capital / meta * 100;

  // Una banca que paga más que lo justo pierde en cada sorteo: basta con
  // cubrir todo y repetir hasta llegar. Ahí no hay techo que calcular.
  if (pago > kCasillasFijo) {
    return TechoMeta(
      capital: capital,
      meta: meta,
      pago: pago,
      fijos: kCasillasFijo,
      probabilidad: 100,
      cota: 100,
      yaLlegaste: false,
    );
  }

  // La cobertura más grande que todavía llega: (capital/n)·p ≥ meta.
  var n = (pago * capital / meta).floor();
  if (n < 1) n = 1;
  if (n > maximo) n = maximo;
  if (n > kCasillasFijo) n = kCasillasFijo;

  return TechoMeta(
    capital: capital,
    meta: meta,
    pago: pago,
    fijos: n,
    probabilidad: n / kCasillasFijo * 100,
    cota: cotaBruta,
    yaLlegaste: false,
  );
}

/// Una estrategia concreta, para compararla contra la de un solo tiro.
class EstrategiaComparada {
  const EstrategiaComparada({
    required this.nombre,
    required this.descripcion,
    required this.cobertura,
    required this.probabilidad,
    required this.probabilidadTeorica,
  });

  final String nombre;
  final String descripcion;

  /// Fijos jugados por sorteo.
  final int cobertura;

  /// Probabilidad medida por simulación, en porcentaje.
  final double probabilidad;

  /// Techo teórico de esa misma estrategia, en porcentaje.
  final double probabilidadTeorica;

  bool get llegaALaMeta => probabilidad > 0;
}

/// Presupuesto por sorteo cuando se reparte el capital en varios tiros.
class PlanRepartido {
  const PlanRepartido({
    required this.tiros,
    required this.porTiro,
    required this.cobertura,
  });

  final int tiros;
  final double porTiro;
  final int cobertura;
}

/// Reparte `capital` en `tiros` jugadas iguales y elige la cobertura que
/// alcanzaría la meta con un solo acierto de la última jugada.
///
/// Es la estrategia intuitiva del jugador («juego todos los días un poco») y
/// sirve para medir cuánto cuesta esa intuición.
PlanRepartido repartirCapital({
  required double capital,
  required double meta,
  required double pago,
  required int tiros,
}) {
  final porTiro = capital / tiros;
  var n = (pago * porTiro / meta).floor();
  if (n < 1) n = 1;
  if (n > kCasillasFijo) n = kCasillasFijo;
  return PlanRepartido(tiros: tiros, porTiro: porTiro, cobertura: n);
}

/// Generador reproducible para las simulaciones del plan.
class _Azar {
  _Azar(int semilla) : _estado = semilla == 0 ? 1 : semilla;
  int _estado;

  int siguiente() {
    var x = _estado;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _estado = x & 0xFFFFFFFF;
    return _estado;
  }

  bool pega(int fijos) => siguiente() % kCasillasFijo < fijos;
}

/// Un tiro único con todo el capital.
double probabilidadUnTiro({
  required double capital,
  required double meta,
  required double pago,
  int repeticiones = 200000,
  int semilla = 7717,
}) {
  final techo = techoParaMeta(capital: capital, meta: meta, pago: pago);
  if (techo.yaLlegaste) return 100;

  final azar = _Azar(semilla);
  var exitos = 0;
  for (var i = 0; i < repeticiones; i++) {
    if (!azar.pega(techo.fijos)) continue;
    if (techo.premio >= meta) exitos++;
  }
  return repeticiones == 0 ? 0 : exitos / repeticiones * 100;
}

/// Muchos tiros pequeños, reinvirtiendo lo que quede.
///
/// Cada sorteo se apuesta una fracción fija del capital actual. Se para al
/// llegar a la meta o al quedarse sin dinero para el siguiente tiro.
double probabilidadRepartida({
  required double capital,
  required double meta,
  required double pago,
  required int cobertura,
  required double fraccion,
  required int sorteos,
  int repeticiones = 20000,
  int semilla = 3313,
}) {
  if (capital >= meta) return 100;
  final azar = _Azar(semilla);
  var exitos = 0;
  final premioPorPeso = pago / cobertura;

  for (var r = 0; r < repeticiones; r++) {
    var saldo = capital;
    var llego = false;
    for (var s = 0; s < sorteos; s++) {
      final apuesta = saldo * fraccion;
      if (apuesta <= 0) break;
      saldo -= apuesta;
      if (azar.pega(cobertura)) {
        saldo += apuesta * premioPorPeso;
      }
      if (saldo >= meta) {
        llego = true;
        break;
      }
    }
    if (llego) exitos++;
  }
  return repeticiones == 0 ? 0 : exitos / repeticiones * 100;
}

/// Compara la estrategia de un solo tiro contra repartir el capital.
///
/// La comparación no es una opinión: sale de simular las dos con el mismo
/// capital, el mismo pago y la misma meta.
List<EstrategiaComparada> compararEstrategias({
  required double capital,
  required double meta,
  required double pago,
  int repeticiones = 20000,
}) {
  final filas = <EstrategiaComparada>[];
  final techo = techoParaMeta(capital: capital, meta: meta, pago: pago);
  if (techo.yaLlegaste) return filas;

  final unTiro = probabilidadUnTiro(
    capital: capital,
    meta: meta,
    pago: pago,
    repeticiones: repeticiones * 10,
  );
  filas.add(
    EstrategiaComparada(
      nombre: 'Un solo tiro',
      descripcion: 'Todo el capital a ${techo.fijos} fijos. Si pega, se llega; '
          'si falla, se pierde todo.',
      cobertura: techo.fijos,
      probabilidad: unTiro,
      probabilidadTeorica: techo.fijos / kCasillasFijo * 100,
    ),
  );

  for (final tiros in <int>[2, 5, 10]) {
    final plan = repartirCapital(
      capital: capital,
      meta: meta,
      pago: pago,
      tiros: tiros,
    );
    final p = probabilidadRepartida(
      capital: capital,
      meta: meta,
      pago: pago,
      cobertura: plan.cobertura,
      fraccion: 1 / tiros,
      sorteos: tiros * 20,
      repeticiones: repeticiones,
    );
    filas.add(
      EstrategiaComparada(
        nombre: 'Repartido en $tiros',
        descripcion: 'Cada tiro apuesta 1/$tiros del saldo con '
            '${plan.cobertura} fijos, hasta ${tiros * 20} sorteos.',
        cobertura: plan.cobertura,
        probabilidad: p,
        probabilidadTeorica: plan.cobertura / kCasillasFijo * 100,
      ),
    );
  }

  filas.sort((a, b) => b.probabilidad.compareTo(a.probabilidad));
  return filas;
}

/// Cuántos sorteos hacen falta, en promedio, para perder el capital con una
/// cobertura dada. Es el otro lado de la decisión: no cuánto se puede ganar,
/// sino cuánto dura.
double sorteosHastaPerderCapital({
  required double capital,
  required int cobertura,
  required double pago,
  double fraccion = 1,
}) {
  final apuesta = capital * fraccion;
  final perdidaPorSorteo = apuesta * (1 - pago / kCasillasFijo);
  if (perdidaPorSorteo <= 0) return double.infinity;
  return capital / perdidaPorSorteo;
}

/// Reglas de estrategia que salen de la cota, no de la costumbre.
const List<String> kReglasEstrategia = <String>[
  'Con pago menor que 100, la probabilidad de llegar a una meta nunca supera '
      'capital/meta. Es una cota matemática, no una advertencia.',
  'La mejor forma de intentarlo es un solo tiro con la cobertura más grande '
      'que todavía alcance la meta: n = p·C/T.',
  'Repartir el capital en muchos tiros pequeños no mejora nada: cada tiro '
      'vuelve a pagar la comisión y además exige acertar varias veces.',
  'Subir el pago es lo único que sube la probabilidad de éxito sin cambiar la '
      'meta: cada punto de pago devuelve un punto de esa probabilidad.',
  'Si la meta es doblar el capital, la cobertura óptima es la mitad del pago: '
      'con pago 80, 40 fijos.',
  'Jugar más sorteos con la misma cobertura no acerca a la meta: aleja, porque '
      'la pérdida esperada se acumula proporcional al número de tiros.',
  'El capital que se puede perder sin cambiar de vida no es una meta: es el '
      'límite que decide si la estrategia es jugable o no.',
];
