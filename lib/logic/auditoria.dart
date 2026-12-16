/// Auditoría estadística del histórico.
///
/// La pregunta que responde: ¿el sorteo se comporta como una urna justa o hay
/// algún sesgo explotable? Se responde con pruebas de hipótesis y su p-valor,
/// no con impresiones.
///
/// Tres advertencias metodológicas que están implementadas aquí:
///
/// 1. Una tabla muy dispersa (pocos casos por casilla) invalida el
///    chi-cuadrado: la aproximación supone 5 o más casos esperados por celda.
///    Cuando no se cumple, la prueba se marca «no concluyente» en vez de
///    devolver un p-valor inventado.
/// 2. Probar veinte hipótesis a la vez produce un falso positivo casi seguro
///    (1 − 0,95²⁰ ≈ 64 %). Por eso el resumen aplica Bonferroni: el p-valor se
///    multiplica por la cantidad de pruebas antes de mirarlo.
/// 3. Un p-valor bajo no es una ventaja: con 100 fijos hay que superar el
///    1,25 % por fijo solo para empatar. Un sesgo del 1,02 % sigue perdiendo.
library;

import 'dart:math' as math;

/// Resultado de una prueba de hipótesis.
class ResultadoPrueba {
  const ResultadoPrueba({
    required this.nombre,
    required this.detalle,
    required this.estadistico,
    required this.gl,
    required this.p,
    required this.muestras,
    required this.concluyente,
  });

  final String nombre;
  final String detalle;
  final double estadistico;
  final int gl;
  final double p;
  final int muestras;

  /// `false` cuando la tabla es demasiado dispersa para creerle al p-valor.
  final bool concluyente;

  bool get haySenal => concluyente && p < 0.05;
  bool get senalFuerte => concluyente && p < 0.01;

  String get veredicto {
    if (!concluyente) return 'muestra insuficiente';
    if (p < 0.01) return 'señal fuerte';
    if (p < 0.05) return 'posible señal';
    return 'sin señal';
  }
}

/// Resumen de una batería de pruebas, con la corrección por comparaciones.
class ResumenAuditoria {
  const ResumenAuditoria({
    required this.pruebas,
    required this.registros,
    required this.ventajaMinima,
  });

  final List<ResultadoPrueba> pruebas;
  final int registros;

  /// Ventaja por fijo que haría falta para empatar con el pago actual.
  final double ventajaMinima;

  int get pruebasValidas => pruebas.where((p) => p.concluyente).length;

  /// Mínimo de pruebas concluyentes para poder afirmar algo del sorteo.
  ///
  /// Con una sola prueba no concluyente a favor no se puede decir «es justo»:
  /// eso sería cambiar un mito por otro.
  static const int minimoPruebas = 4;

  /// p-valor más pequeño, corregido por la cantidad de pruebas.
  double get pMinimoCorregido {
    final validas = pruebas.where((p) => p.concluyente).toList();
    if (validas.isEmpty) return 1;
    var minimo = 1.0;
    for (final prueba in validas) {
      if (prueba.p < minimo) minimo = prueba.p;
    }
    return (minimo * validas.length).clamp(0.0, 1.0);
  }

  /// `true` solo si hay muestra suficiente y ninguna prueba sobrevive a la
  /// corrección.
  bool get sinSesgoDemostrable =>
      pruebasValidas >= minimoPruebas && pMinimoCorregido >= 0.05;

  String get veredicto {
    if (pruebasValidas < minimoPruebas) {
      return 'No hay datos suficientes para concluir: hacen falta más sorteos '
          'para que las pruebas tengan potencia.';
    }
    if (sinSesgoDemostrable) {
      return 'El histórico se comporta como un sorteo justo: ninguna prueba '
          'sobrevive a la corrección por comparaciones.';
    }
    return 'Hay al menos una prueba que sobrevive a la corrección. Antes de '
        'creerle, confírmala en un período que no se haya usado para '
        'encontrarla.';
  }
}

// --- funciones especiales -------------------------------------------------

const double _epsilon = 3e-12;
const double _minimo = 1e-300;
const int _iteraciones = 300;

/// Logaritmo de la función gamma (aproximación de Lanczos).
double logGamma(double x) {
  const coeficientes = <double>[
    676.5203681218851,
    -1259.1392167224028,
    771.32342877765313,
    -176.61502916214059,
    12.507343278686905,
    -0.13857109526572012,
    9.9843695780195716e-6,
    1.5056327351493116e-7,
  ];
  if (x < 0.5) {
    return math.log(math.pi / math.sin(math.pi * x)) - logGamma(1 - x);
  }
  final z = x - 1;
  var a = 0.99999999999980993;
  final t = z + 7.5;
  for (var i = 0; i < coeficientes.length; i++) {
    a += coeficientes[i] / (z + i + 1);
  }
  return 0.5 * math.log(2 * math.pi) + (z + 0.5) * math.log(t) - t + math.log(a);
}

/// Gamma incompleta regularizada Q(a, x) = 1 − P(a, x).
double gammaQ(double a, double x) {
  if (x <= 0) return 1;
  if (x < a + 1) {
    // Serie para P(a, x).
    var suma = 1 / a;
    var termino = suma;
    var ap = a;
    for (var n = 0; n < _iteraciones; n++) {
      ap += 1;
      termino *= x / ap;
      suma += termino;
      if (termino.abs() < suma.abs() * _epsilon) break;
    }
    final p = suma * math.exp(-x + a * math.log(x) - logGamma(a));
    return (1 - p).clamp(0.0, 1.0);
  }

  // Fracción continua para Q(a, x).
  var b = x + 1 - a;
  var c = 1 / _minimo;
  var d = 1 / b;
  var h = d;
  for (var i = 1; i <= _iteraciones; i++) {
    final an = -i * (i - a);
    b += 2;
    d = an * d + b;
    if (d.abs() < _minimo) d = _minimo;
    c = b + an / c;
    if (c.abs() < _minimo) c = _minimo;
    d = 1 / d;
    final delta = d * c;
    h *= delta;
    if ((delta - 1).abs() < _epsilon) break;
  }
  return (math.exp(-x + a * math.log(x) - logGamma(a)) * h).clamp(0.0, 1.0);
}

/// P(X > x) para una chi-cuadrado con `gl` grados de libertad.
double chi2PValor(double x, int gl) {
  if (gl <= 0) return 1;
  if (x <= 0) return 1;
  return gammaQ(gl / 2, x / 2);
}

/// p-valor exacto de una binomial de dos colas (método de la probabilidad
/// observada: se suman todos los resultados tan probables como el observado).
///
/// Se usa en el backtest, donde `n` puede ser 60.000 y la aproximación normal
/// dejaría de valer justo en la zona interesante.
double pValorBinomial(int exitos, int n, double p) {
  if (n <= 0) return 1;
  if (p <= 0 || p >= 1) return 1;
  final k = exitos.clamp(0, n);
  final lnn = logGamma(n + 1);
  double logProb(int i) =>
      lnn -
      logGamma(i + 1.0) -
      logGamma(n - i + 1.0) +
      i * math.log(p) +
      (n - i) * math.log(1 - p);

  final observado = logProb(k);
  var total = 0.0;
  for (var i = 0; i <= n; i++) {
    final lp = logProb(i);
    if (lp <= observado + 1e-9) total += math.exp(lp);
  }
  return total.clamp(0.0, 1.0);
}

/// z de una tasa observada frente a la esperada.
double zDeTasa(int aciertos, int sorteos, double esperado) {
  if (sorteos <= 0) return 0;
  final se = math.sqrt(esperado * (1 - esperado) / sorteos);
  if (se == 0) return 0;
  return (aciertos / sorteos - esperado) / se;
}

/// p-valor de dos colas para una tasa observada.
///
/// Usa la binomial exacta cuando la muestra es chica y la normal con
/// corrección de continuidad cuando es grande: con 60.000 sorteos la exacta
/// suma 60.000 términos para dar el mismo número.
double pValorTasa(int aciertos, int n, double p) {
  if (n <= 0 || p <= 0 || p >= 1) return 1;
  final esperado = n * p;
  if (esperado < 30 || n * (1 - p) < 30) {
    return pValorBinomial(aciertos, n, p);
  }
  final z = zDeTasa(aciertos, n, p);
  final corregido = (z.abs() - 0.5 / math.sqrt(esperado * (1 - p))).clamp(0.0, 99.0);
  return (2 * (1 - normalAcumulada(corregido))).clamp(0.0, 1.0);
}

/// Distribución normal estándar acumulada (Abramowitz y Stegun 7.1.26, error
/// menor que 1,5·10⁻⁷).
double normalAcumulada(double z) {
  final x = z.abs();
  const b1 = 0.319381530;
  const b2 = -0.356563782;
  const b3 = 1.781477937;
  const b4 = -1.821255978;
  const b5 = 1.330274429;
  const p = 0.2316419;
  const c = 0.3989422804014327;
  final t = 1 / (1 + p * x);
  final polinomio = t * (b1 + t * (b2 + t * (b3 + t * (b4 + t * b5))));
  final cola = c * math.exp(-x * x / 2) * polinomio;
  return z >= 0 ? 1 - cola : cola;
}

// --- pruebas --------------------------------------------------------------

/// Uniformidad de una lista de valores en `casillas` categorías.
ResultadoPrueba pruebaUniformidad({
  required String nombre,
  required List<int> valores,
  int casillas = 100,
}) {
  final n = valores.length;
  final conteo = List<int>.filled(casillas, 0);
  var fuera = 0;
  for (final valor in valores) {
    if (valor < 0 || valor >= casillas) {
      fuera++;
      continue;
    }
    conteo[valor]++;
  }

  final validos = n - fuera;
  final esperado = validos / casillas;
  var chi = 0.0;
  for (final observado in conteo) {
    final diferencia = observado - esperado;
    chi += diferencia * diferencia / esperado;
  }
  final gl = casillas - 1;
  final suficiente = esperado >= 5;

  return ResultadoPrueba(
    nombre: nombre,
    detalle: '$validos casos repartidos en $casillas casillas '
        '(esperado ${esperado.toStringAsFixed(1)} por casilla)',
    estadistico: chi,
    gl: gl,
    p: suficiente ? chi2PValor(chi, gl) : 1,
    muestras: validos,
    concluyente: suficiente,
  );
}

/// Independencia entre dos variables categóricas (tabla de contingencia).
///
/// Se usa para la pareja decena × terminal: si el sorteo fuera de dos urnas
/// independientes, ninguna combinación debería sobrar.
ResultadoPrueba pruebaIndependencia({
  required String nombre,
  required List<int> filas,
  required List<int> columnas,
  int categorias = 10,
}) {
  final n = math.min(filas.length, columnas.length);
  final tabla = <int, int>{};
  final porFila = List<int>.filled(categorias, 0);
  final porColumna = List<int>.filled(categorias, 0);
  for (var i = 0; i < n; i++) {
    final f = filas[i];
    final c = columnas[i];
    if (f < 0 || f >= categorias || c < 0 || c >= categorias) continue;
    tabla[f * categorias + c] = (tabla[f * categorias + c] ?? 0) + 1;
    porFila[f]++;
    porColumna[c]++;
  }

  var chi = 0.0;
  var celdasValidas = 0;
  var celdasDispersas = 0;
  var filasUsadas = 0;
  var columnasUsadas = 0;
  for (var f = 0; f < categorias; f++) {
    if (porFila[f] > 0) filasUsadas++;
    for (var c = 0; c < categorias; c++) {
      if (porFila[f] == 0 || porColumna[c] == 0) continue;
      final esperado = porFila[f] * porColumna[c] / n;
      if (esperado < 5) {
        celdasDispersas++;
        continue;
      }
      celdasValidas++;
      final observado = tabla[f * categorias + c] ?? 0;
      chi += (observado - esperado) * (observado - esperado) / esperado;
    }
  }
  for (var c = 0; c < categorias; c++) {
    if (porColumna[c] > 0) columnasUsadas++;
  }

  final gl = math.max(1, (filasUsadas - 1) * (columnasUsadas - 1));
  // Si alguna celda esperada queda por debajo de 5, la aproximación deja de
  // valer y se prefiere no concluir antes que publicar un p-valor engañoso.
  // Lo mismo si la tabla quedó con una sola fila o columna: ahí chi-cuadrado
  // no prueba independencia de nada.
  final suficientes =
      celdasDispersas == 0 && filasUsadas >= 3 && columnasUsadas >= 3;

  return ResultadoPrueba(
    nombre: nombre,
    detalle: celdasDispersas == 0
        ? '$n parejas · $celdasValidas celdas con 5 o más casos'
        : '$n parejas · $celdasDispersas celdas con menos de 5 casos',
    estadistico: chi,
    gl: gl,
    p: suficientes ? chi2PValor(chi, gl) : 1,
    muestras: n,
    concluyente: suficientes,
  );
}

/// Memoria del sorteo: ¿el valor de hoy predice el de mañana?
///
/// Se prueba la matriz de transición de 10×10 sobre los dígitos. Es la prueba
/// correcta para «¿tiene memoria?»: si el proceso es independiente, cada fila
/// debe reproducir la distribución general.
ResultadoPrueba pruebaMemoria({
  required String nombre,
  required List<int> valores,
  int categorias = 10,
}) {
  if (valores.length < 500) {
    return ResultadoPrueba(
      nombre: nombre,
      detalle: 'hacen falta al menos 500 sorteos',
      estadistico: 0,
      gl: 0,
      p: 1,
      muestras: valores.length,
      concluyente: false,
    );
  }

  final n = valores.length - 1;
  final tabla = List<List<int>>.generate(
    categorias,
    (_) => List<int>.filled(categorias, 0),
  );
  final porFila = List<int>.filled(categorias, 0);
  final porColumna = List<int>.filled(categorias, 0);
  for (var i = 0; i < n; i++) {
    final f = valores[i];
    final c = valores[i + 1];
    if (f < 0 || f >= categorias || c < 0 || c >= categorias) continue;
    tabla[f][c]++;
    porFila[f]++;
    porColumna[c]++;
  }

  var chi = 0.0;
  var celdasValidas = 0;
  var celdasDispersas = 0;
  var filasUsadas = 0;
  var columnasUsadas = 0;
  for (var f = 0; f < categorias; f++) {
    if (porFila[f] > 0) filasUsadas++;
    for (var c = 0; c < categorias; c++) {
      if (porFila[f] == 0 || porColumna[c] == 0) continue;
      final esperado = porFila[f] * porColumna[c] / n;
      if (esperado < 5) {
        celdasDispersas++;
        continue;
      }
      celdasValidas++;
      final diferencia = tabla[f][c] - esperado;
      chi += diferencia * diferencia / esperado;
    }
  }
  for (var c = 0; c < categorias; c++) {
    if (porColumna[c] > 0) columnasUsadas++;
  }

  final gl = math.max(1, (filasUsadas - 1) * (columnasUsadas - 1));
  final suficientes =
      celdasDispersas == 0 && filasUsadas >= 3 && columnasUsadas >= 3;

  return ResultadoPrueba(
    nombre: nombre,
    detalle: celdasDispersas == 0
        ? '$n transiciones · $celdasValidas celdas con 5 o más casos'
        : '$n transiciones · $celdasDispersas celdas con menos de 5 casos',
    estadistico: chi,
    gl: gl,
    p: suficientes ? chi2PValor(chi, gl) : 1,
    muestras: n,
    concluyente: suficientes,
  );
}

/// Corre una batería completa sobre una serie de sorteos.
///
/// `fijos` son los dos últimos dígitos en orden cronológico; `centenas` es
/// opcional y solo se audita si se entrega.
ResumenAuditoria auditarSerie({
  required String etiqueta,
  required List<int> fijos,
  List<int>? centenas,
  double pago = 80,
}) {
  final decenas = <int>[for (final f in fijos) f ~/ 10];
  final terminales = <int>[for (final f in fijos) f % 10];

  return ResumenAuditoria(
    registros: fijos.length,
    ventajaMinima: 1 / pago,
    pruebas: <ResultadoPrueba>[
      pruebaUniformidad(
        nombre: '$etiqueta · fijo',
        valores: fijos,
        casillas: 100,
      ),
      pruebaUniformidad(
        nombre: '$etiqueta · decena',
        valores: decenas,
        casillas: 10,
      ),
      pruebaUniformidad(
        nombre: '$etiqueta · terminal',
        valores: terminales,
        casillas: 10,
      ),
      if (centenas != null)
        pruebaUniformidad(
          nombre: '$etiqueta · centena',
          valores: centenas,
          casillas: 10,
        ),
      pruebaIndependencia(
        nombre: '$etiqueta · decena × terminal',
        filas: decenas,
        columnas: terminales,
      ),
      pruebaMemoria(
        nombre: '$etiqueta · memoria de la decena',
        valores: decenas,
        categorias: 10,
      ),
      pruebaMemoria(
        nombre: '$etiqueta · memoria del terminal',
        valores: terminales,
        categorias: 10,
      ),
    ],
  );
}
