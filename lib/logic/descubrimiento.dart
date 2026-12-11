/// Buscador de métodos de predicción.
///
/// La idea es simple y es la única forma honesta de «descubrir» algo: en lugar
/// de que alguien proponga un método y lo defienda, aquí se enumeran cuarenta
/// familias de métodos, se miden **todas con la misma vara** y se corrige el
/// resultado por la cantidad de intentos.
///
/// # El protocolo
///
/// 1. **Descubrimiento**: cada hipótesis se mide sobre los primeros 60 % de los
///    sorteos de cada serie. Es donde se permite «encontrar» algo.
/// 2. **Confirmación**: se vuelve a medir sobre el 40 % restante, que la
///    búsqueda no vio. Un hallazgo que no se repite ahí era ruido.
/// 3. **Corrección por falsos descubrimientos** (Benjamini-Hochberg): buscar
///    cuarenta métodos y quedarse con el mejor es una máquina de inventar
///    señales. Con 40 hipótesis × 3 endpoints se hacen 120 pruebas; a un umbral
///    de 0,05 se esperan 6 «hallazgos» sin que exista nada. El q-valor es el
///    p-valor ya corregido por ese efecto.
///
/// Una hipótesis solo se marca como candidata si su q-valor baja de 0,10 **y**
/// su efecto tiene el mismo signo en la confirmación. Todo lo demás se publica
/// igual, con su número, para que se vea lo que se probó.
///
/// # Por qué cuarenta y no tres
///
/// Porque las cuarenta salen de las creencias reales del juego: frecuencia,
/// atraso, series, ciclos de suma, saltos de valor, inversos, espejos, vecinos,
/// cruce de los dos últimos, arrastre de un dígito, bajada, suma
/// complementaria, raíz digital, paridad, día de la semana, mes, transiciones
/// de decena y de terminal (de orden 1 y 2). Si el sorteo tuviera memoria de
/// alguna forma, alguna de estas la tocaría.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'auditoria.dart' show pValorTasa, zDeTasa;
import 'backtest.dart' show SerieFijos;
import 'ventana.dart';

/// Familia a la que pertenece una hipótesis.
enum FamiliaHipotesis {
  frecuencia('Frecuencia'),
  atraso('Atraso'),
  transicion('Transición'),
  ciclo('Ciclo de suma'),
  forma('Forma del número'),
  calendario('Calendario');

  const FamiliaHipotesis(this.etiqueta);

  final String etiqueta;
}

/// Una hipótesis concreta del catálogo.
class Hipotesis {
  const Hipotesis({
    required this.codigo,
    required this.nombre,
    required this.familia,
    required this.descripcion,
  });

  final String codigo;
  final String nombre;
  final FamiliaHipotesis familia;
  final String descripcion;
}

/// Resultado medido de una hipótesis.
class Candidato {
  const Candidato({
    required this.hipotesis,
    required this.cortes,
    required this.aciertos1,
    required this.aciertos3,
    required this.aciertos10,
    required this.cortesConfirmacion,
    required this.aciertos1Confirmacion,
    required this.aciertos10Confirmacion,
    required this.z1,
    required this.p1,
    required this.q1,
    required this.z10,
    required this.z1Confirmacion,
    required this.z10Confirmacion,
  });

  final Hipotesis hipotesis;

  /// Cortes evaluados en la mitad de descubrimiento.
  final int cortes;
  final int aciertos1;
  final int aciertos3;
  final int aciertos10;

  /// Cortes y aciertos en la mitad de confirmación.
  final int cortesConfirmacion;
  final int aciertos1Confirmacion;
  final int aciertos10Confirmacion;

  final double z1;
  final double p1;

  /// p-valor corregido por falsos descubrimientos para este endpoint.
  final double q1;

  final double z10;
  final double z1Confirmacion;
  final double z10Confirmacion;

  /// Tasa de acierto del primer fijo, en porcentaje.
  double get tasa1 => cortes == 0 ? 0 : aciertos1 / cortes * 100;

  /// Tasa de acierto del primero en la mitad de confirmación.
  double get tasa1Confirmacion =>
      cortesConfirmacion == 0 ? 0 : aciertos1Confirmacion / cortesConfirmacion * 100;

  /// Tasa de acierto jugando los diez primeros.
  double get tasa10 => cortes == 0 ? 0 : aciertos10 / cortes * 100;

  /// Diferencia contra el azar en puntos porcentuales, primer fijo.
  double get exceso => tasa1 - 1;

  /// `true` si sobrevive al protocolo completo.
  ///
  /// Hacen falta las tres cosas: q-valor bajo, efecto positivo en la
  /// confirmación y muestra suficiente para que el signo signifique algo.
  bool get sobrevive =>
      q1 < 0.10 && z1 > 0 && z1Confirmacion > 0 && cortesConfirmacion >= 500;

  /// Lo que se puede decir de este candidato sin exagerar.
  String get veredicto {
    if (sobrevive) {
      return 'Sobrevive al protocolo. Antes de jugarlo hace falta una '
          'confirmación con sorteos nuevos, fuera de este archivo.';
    }
    if (q1 < 0.10) {
      return 'Pasa el corte en el descubrimiento pero no se repite en la '
          'confirmación: era ruido.';
    }
    if (z1.abs() > 2) {
      return 'Se aparta del azar sin llegar a sobrevivir a la corrección: es '
          'lo que se espera encontrar al probar cuarenta métodos.';
    }
    return 'Indistinguible del azar.';
  }
}

/// Todo lo que devolvió una búsqueda.
class ResultadoBusqueda {
  const ResultadoBusqueda({
    required this.candidatos,
    required this.cortes,
    required this.cortesConfirmacion,
    required this.hipotesis,
    required this.pruebas,
    required this.series,
    required this.fraccionDescubrimiento,
    required this.ventana,
  });

  /// Ordenados por p-valor ascendente (el más prometedor primero).
  final List<Candidato> candidatos;

  final int cortes;
  final int cortesConfirmacion;

  /// Cuántas hipótesis se probaron.
  final int hipotesis;

  /// Cuántas pruebas se hicieron en total (hipótesis × endpoints).
  final int pruebas;

  final int series;
  final double fraccionDescubrimiento;

  /// Ventana de años sobre la que se midió.
  final VentanaAnios ventana;

  int get supervivientes => candidatos.where((c) => c.sobrevive).length;

  /// Lo que la ventana puede ver en el primer fijo.
  PoderDeteccion get poder1 => poderDe(cortes, 0.01);

  /// Lo que la ventana puede ver jugando los diez primeros.
  PoderDeteccion get poder10 => poderDe(cortes, 0.10);

  /// El mejor z del primer fijo, en valor absoluto.
  double get maximoZ => candidatos.isEmpty
      ? 0
      : candidatos.map((c) => c.z1.abs()).reduce(math.max);

  /// p-valor del conjunto: probabilidad de ver un z así al probar `pruebas`.
  double get pFamiliar {
    if (candidatos.isEmpty || pruebas == 0) return 1;
    final minimo = candidatos.map((c) => c.p1).reduce(math.min);
    return math.min(1, minimo * pruebas);
  }

  /// Media de los z del primer fijo. Si la búsqueda es honesta, ronda 0.
  double get mediaZ {
    if (candidatos.isEmpty) return 0;
    final suma = candidatos.map((c) => c.z1).reduce((a, b) => a + b);
    return suma / candidatos.length;
  }

  /// Desviación de los z. Un valor muy por encima de 1 indicaría señal.
  double get desviacionZ {
    if (candidatos.length < 2) return 0;
    final m = mediaZ;
    final suma = candidatos
        .map((c) => (c.z1 - m) * (c.z1 - m))
        .reduce((a, b) => a + b);
    return math.sqrt(suma / (candidatos.length - 1));
  }

  String get veredicto {
    if (supervivientes > 0) {
      return 'De $hipotesis métodos probados en la ventana ${ventana.etiqueta}, '
          '$supervivientes sobreviven a la corrección por falsos '
          'descubrimientos. Eso no es una licencia para jugarlos: hace falta '
          'confirmarlos con sorteos que no estaban en este archivo.';
    }
    return 'De $hipotesis métodos probados sobre $cortes cortes de la ventana '
        '${ventana.etiqueta}, ninguno supera al azar después de corregir por la '
        'cantidad de intentos. El mejor z es ${maximoZ.toStringAsFixed(2)}, y '
        'con $pruebas pruebas se espera encontrar uno así por puro azar. Esta '
        'ventana puede ver diferencias de ${poder10.excesoDetectable.toStringAsFixed(2)} '
        'puntos en los diez primeros; lo más fino que eso queda sin '
        'distinguir.';
  }
}

/// Ajustes de la búsqueda.
class ConfiguracionBusqueda {
  const ConfiguracionBusqueda({
    this.calentamiento = 300,
    this.paso = 1,
    this.fraccionDescubrimiento = 0.6,
    this.maxSeries = 0,
    this.maxCortes = 0,
    this.ventana = VentanaAnios.todo,
  });

  /// Sorteos que se dejan al principio de cada serie para que las ventanas
  /// tengan de qué agarrarse.
  final int calentamiento;

  /// Se evalúa uno de cada `paso` cortes. Con 1 se evalúan todos.
  final int paso;

  /// Fracción inicial de cada serie usada para descubrir.
  final double fraccionDescubrimiento;

  /// Limita la cantidad de series (0 = todas). Para pruebas rápidas.
  final int maxSeries;

  /// Limita los cortes por serie (0 = todos).
  final int maxCortes;

  /// Ventana de años en la que se piden los aciertos.
  ///
  /// La ventana recorta **la evaluación**, no el aprendizaje: el modelo sigue
  /// viendo todo lo anterior para calcular sus frecuencias y atrasos. Es lo que
  /// hace un analista: sabe lo viejo y mide en lo nuevo.
  final VentanaAnios ventana;
}

/// Cuánto puede ver una ventana.
///
/// Un buscador no es infinitamente sensible: con `n` cortes, un exceso menor
/// que este pasa desapercibido. Publicarlo junto al resultado es la diferencia
/// entre «no hay nada» y «no se puede ver».
class PoderDeteccion {
  const PoderDeteccion({
    required this.cortes,
    required this.azar,
    required this.excesoDetectable,
  });

  final int cortes;

  /// Tasa esperada por azar, en tanto por uno.
  final double azar;

  /// Exceso de acierto que haría falta para detectar algo, en puntos
  /// porcentuales, exigiendo tres desvíos.
  final double excesoDetectable;

  /// Tasa que habría que observar para que el hallazgo cuente, en porcentaje.
  double get tasaNecesaria => azar * 100 + excesoDetectable;

  /// `true` si la ventana tiene muestra suficiente para ver diferencias
  /// pequeñas (menos de medio punto en el primer fijo).
  bool get ventanaAmplia => excesoDetectable <= 1;
}

/// Exceso mínimo detectable con `cortes` a una tasa base `azar`.
///
/// Sale de la desviación estándar de una proporción: `z·√(p(1−p)/n)`.
/// Con 5.000 cortes y azar del 10 %, el umbral de tres desvíos está en 1,27
/// puntos: nada más fino que eso se puede afirmar.
double excesoMinimoDetectable(int cortes, double azar, {double z = 3}) {
  if (cortes <= 0) return 100;
  final se = math.sqrt(azar * (1 - azar) / cortes);
  return z * se * 100;
}

PoderDeteccion poderDe(int cortes, double azar) => PoderDeteccion(
      cortes: cortes,
      azar: azar,
      excesoDetectable: excesoMinimoDetectable(cortes, azar),
    );

// --- el catálogo -----------------------------------------------------------

const List<int> _ventanas = <int>[10, 20, 30, 50, 100, 200, 500];
const List<int> _saltos = <int>[1, 7, 13, 17, 29, 37, 49, 60];
const List<int> _saltosValor = <int>[1, 3, 9, 11];

/// Catálogo de hipótesis. Cada entrada es una forma concreta de ordenar los
/// cien fijos; el motor se encarga de medirlas todas igual.
List<Hipotesis> catalogoHipotesis() {
  final lista = <Hipotesis>[];
  for (final w in _ventanas) {
    lista.add(
      Hipotesis(
        codigo: 'FREC$w',
        nombre: 'Frecuencia $w',
        familia: FamiliaHipotesis.frecuencia,
        descripcion: 'Los más salidos en los últimos $w sorteos.',
      ),
    );
  }
  lista.add(
    const Hipotesis(
      codigo: 'ATR',
      nombre: 'Más atrasados',
      familia: FamiliaHipotesis.atraso,
      descripcion: 'Los que llevan más sorteos sin salir.',
    ),
  );
  for (final w in <int>[30, 100]) {
    lista.add(
      Hipotesis(
        codigo: 'FRIO$w',
        nombre: 'Más fríos ($w)',
        familia: FamiliaHipotesis.atraso,
        descripcion: 'Los menos salidos en los últimos $w sorteos.',
      ),
    );
  }
  lista.addAll(
    const <Hipotesis>[
      Hipotesis(
        codigo: 'MDEC',
        nombre: 'Transición de decena',
        familia: FamiliaHipotesis.transicion,
        descripcion: 'Qué decena siguió a la última decena.',
      ),
      Hipotesis(
        codigo: 'MTER',
        nombre: 'Transición de terminal',
        familia: FamiliaHipotesis.transicion,
        descripcion: 'Qué terminal siguió a la última terminal.',
      ),
      Hipotesis(
        codigo: 'MCOMB',
        nombre: 'Transición combinada',
        familia: FamiliaHipotesis.transicion,
        descripcion: 'Decena y terminal por separado, multiplicadas.',
      ),
      Hipotesis(
        codigo: 'MDEC2',
        nombre: 'Transición de decena (orden 2)',
        familia: FamiliaHipotesis.transicion,
        descripcion: 'Qué decena siguió a las dos últimas decenas.',
      ),
    ],
  );
  for (final s in _saltos) {
    lista.add(
      Hipotesis(
        codigo: 'CICLO$s',
        nombre: 'Ciclo +$s',
        familia: FamiliaHipotesis.ciclo,
        descripcion: 'Últimos fijos desplazados $s posiciones en módulo 100.',
      ),
    );
  }
  lista.addAll(
    const <Hipotesis>[
      Hipotesis(
        codigo: 'INV',
        nombre: 'Inverso',
        familia: FamiliaHipotesis.forma,
        descripcion: 'Los dígitos del último fijo, al revés.',
      ),
      Hipotesis(
        codigo: 'ESPEJO',
        nombre: 'Espejo',
        familia: FamiliaHipotesis.forma,
        descripcion: 'El complemento a 99 de los últimos fijos.',
      ),
      Hipotesis(
        codigo: 'VECINO',
        nombre: 'Vecinos',
        familia: FamiliaHipotesis.forma,
        descripcion: 'El anterior y el siguiente de cada último fijo.',
      ),
      Hipotesis(
        codigo: 'SUMA',
        nombre: 'Misma suma de dígitos',
        familia: FamiliaHipotesis.forma,
        descripcion: 'Fijos cuya suma de dígitos iguala la del último.',
      ),
      Hipotesis(
        codigo: 'PAR',
        nombre: 'Misma paridad',
        familia: FamiliaHipotesis.forma,
        descripcion: 'Fijos con la paridad de dígitos del último.',
      ),
      Hipotesis(
        codigo: 'DOCENA',
        nombre: 'Misma docena de decena',
        familia: FamiliaHipotesis.forma,
        descripcion: 'Fijos de la misma tercera parte del tablero.',
      ),
      Hipotesis(
        codigo: 'DIA',
        nombre: 'Día de la semana',
        familia: FamiliaHipotesis.calendario,
        descripcion: 'Los más salidos en ese día de la semana.',
      ),
      Hipotesis(
        codigo: 'MES',
        nombre: 'Mes',
        familia: FamiliaHipotesis.calendario,
        descripcion: 'Los más salidos en ese mes.',
      ),
      Hipotesis(
        codigo: 'TRANS2TER',
        nombre: 'Transición de terminal (orden 2)',
        familia: FamiliaHipotesis.transicion,
        descripcion: 'Qué terminal siguió a las dos últimas terminales.',
      ),
      // Cruce: la decena de un sorteo con la terminal del otro. Es uno de los
      // métodos que más se juega a mano, y nunca se había medido aquí.
      Hipotesis(
        codigo: 'CRUCE',
        nombre: 'Cruce de los dos últimos',
        familia: FamiliaHipotesis.forma,
        descripcion: 'Decena del último con terminal del penúltimo, y al revés.',
      ),
      Hipotesis(
        codigo: 'ARRASTRE',
        nombre: 'Arrastre de un dígito',
        familia: FamiliaHipotesis.forma,
        descripcion: 'Fijos que comparten decena o terminal con el último.',
      ),
      Hipotesis(
        codigo: 'BAJADA',
        nombre: 'Bajada',
        familia: FamiliaHipotesis.forma,
        descripcion: 'Los dos dígitos del último, uno menos cada uno.',
      ),
      Hipotesis(
        codigo: 'ANTISUMA',
        nombre: 'Suma complementaria',
        familia: FamiliaHipotesis.forma,
        descripcion: 'Fijos cuya suma de dígitos completa 18 con la del último.',
      ),
      Hipotesis(
        codigo: 'RAIZ9',
        nombre: 'Raíz digital',
        familia: FamiliaHipotesis.forma,
        descripcion: 'Fijos con la misma raíz digital que el último.',
      ),
    ],
  );
  // Saltos de valor: al fijo se le suma una constante y se da la vuelta al
  // tablero. Distinto del ciclo, que desplaza la lista de sorteos en el tiempo.
  for (final salto in _saltosValor) {
    lista.add(
      Hipotesis(
        codigo: 'SALTO$salto',
        nombre: 'Salto +$salto',
        familia: FamiliaHipotesis.ciclo,
        descripcion: 'Últimos fijos más $salto, en módulo 100.',
      ),
    );
  }
  return lista;
}

// --- estado incremental ----------------------------------------------------

/// Todo lo que hace falta para puntuar sin volver a recorrer el historial.
///
/// Cada sorteo que «entra» cuesta O(1): se actualizan contadores. Así el
/// buscador puede recorrer decenas de miles de sorteos sin volverse cuadrático.
class _Estado {
  _Estado({required this.fijos, required this.ordenes})
      : ultimo = Int32List(kCasillas)..fillRange(0, kCasillas, -1),
        total = Int32List(kCasillas),
        decenas = Int32List(kCasillas),
        terminales = Int32List(kCasillas),
        transDec = Int32List(100),
        filaDec = Int32List(10),
        transTer = Int32List(100),
        filaTer = Int32List(10),
        transDec2 = Int32List(1000),
        filaDec2 = Int32List(100),
        transTer2 = Int32List(1000),
        filaTer2 = Int32List(100),
        cuentaDia = Int32List(7 * kCasillas),
        cuentaMes = Int32List(13 * kCasillas) {
    for (final w in _ventanas) {
      ventanas[w] = Int32List(kCasillas);
    }
  }

  static const int kCasillas = 100;

  final List<int> fijos;
  final List<int> ordenes;

  /// Sorteos ya incorporados: el corte `t` solo ve `fijos[0..t)`.
  int t = 0;

  final Int32List ultimo;
  final Int32List total;
  final Int32List decenas;
  final Int32List terminales;

  final Map<int, Int32List> ventanas = <int, Int32List>{};

  final Int32List transDec;
  final Int32List filaDec;
  final Int32List transTer;
  final Int32List filaTer;
  final Int32List transDec2;
  final Int32List filaDec2;
  final Int32List transTer2;
  final Int32List filaTer2;

  final Int32List cuentaDia;
  final Int32List cuentaMes;

  /// Incorpora el sorteo `i` al estado.
  void incorporar(int i) {
    final f = fijos[i];
    if (f < 0 || f >= kCasillas) return;

    total[f]++;
    ultimo[f] = i;
    decenas[f ~/ 10]++;
    terminales[f % 10]++;

    for (final entrada in ventanas.entries) {
      final w = entrada.key;
      final conteo = entrada.value;
      conteo[f]++;
      final saliente = i - w;
      if (saliente >= 0) {
        final v = fijos[saliente];
        if (v >= 0 && v < kCasillas && conteo[v] > 0) conteo[v]--;
      }
    }

    if (i >= 1) {
      final previo = fijos[i - 1];
      if (previo >= 0 && previo < kCasillas) {
        transDec[(previo ~/ 10) * 10 + (f ~/ 10)]++;
        filaDec[previo ~/ 10]++;
        transTer[(previo % 10) * 10 + (f % 10)]++;
        filaTer[previo % 10]++;
        if (i >= 2) {
          final anteprevio = fijos[i - 2];
          if (anteprevio >= 0 && anteprevio < kCasillas) {
            final estado = (anteprevio ~/ 10) * 10 + (previo ~/ 10);
            transDec2[estado * 10 + (f ~/ 10)]++;
            filaDec2[estado]++;
            final estadoTer = (anteprevio % 10) * 10 + (previo % 10);
            transTer2[estadoTer * 10 + (f % 10)]++;
            filaTer2[estadoTer]++;
          }
        }
      }
    }

    final orden = ordenes[i];
    cuentaDia[_diaSemana(orden) * kCasillas + f]++;
    cuentaMes[_mes(orden) * kCasillas + f]++;

    t = i + 1;
  }
}

int _diaSemana(int orden) {
  final anio = orden ~/ 10000;
  var mes = (orden ~/ 100) % 100;
  final dia = orden % 100;
  var y = anio;
  if (mes < 3) {
    mes += 12;
    y -= 1;
  }
  final k = y % 100;
  final j = y ~/ 100;
  // Zeller: 0 = sábado, 1 = domingo, 2 = lunes…
  final h = (dia + (13 * (mes + 1)) ~/ 5 + k + k ~/ 4 + j ~/ 4 + 5 * j) % 7;
  return (h + 5) % 7;
}

int _mes(int orden) {
  final m = (orden ~/ 100) % 100;
  return m.clamp(1, 12);
}

// --- puntuadores -----------------------------------------------------------

void _pFrecuencia(_Estado e, Float64List out, int w) {
  final c = e.ventanas[w]!;
  for (var f = 0; f < _Estado.kCasillas; f++) {
    out[f] = c[f].toDouble();
  }
}

void _pFrio(_Estado e, Float64List out, int w) {
  final c = e.ventanas[w]!;
  for (var f = 0; f < _Estado.kCasillas; f++) {
    out[f] = -c[f].toDouble();
  }
}

void _pAtraso(_Estado e, Float64List out) {
  for (var f = 0; f < _Estado.kCasillas; f++) {
    out[f] = e.ultimo[f] < 0 ? (e.t + 1).toDouble() : (e.t - e.ultimo[f]).toDouble();
  }
}

void _pMarkovDecena(_Estado e, Float64List out) {
  if (e.t == 0) {
    out.fillRange(0, _Estado.kCasillas, 0);
    return;
  }
  final previo = e.fijos[e.t - 1];
  final fila = previo ~/ 10;
  final n = e.filaDec[fila];
  for (var f = 0; f < _Estado.kCasillas; f++) {
    final d = f ~/ 10;
    final c = e.transDec[fila * 10 + d];
    // Dentro de la decena se reparte por frecuencia total: así el desempate no
    // es arbitrario.
    out[f] = n == 0 ? 0 : c / n + 1e-6 * e.total[f] / (e.t == 0 ? 1 : e.t);
  }
}

void _pMarkovTerminal(_Estado e, Float64List out) {
  if (e.t == 0) {
    out.fillRange(0, _Estado.kCasillas, 0);
    return;
  }
  final previo = e.fijos[e.t - 1] % 10;
  final n = e.filaTer[previo];
  for (var f = 0; f < _Estado.kCasillas; f++) {
    final t = f % 10;
    out[f] = n == 0 ? 0 : e.transTer[previo * 10 + t] / n;
  }
}

void _pMarkovCombinado(_Estado e, Float64List out) {
  if (e.t == 0) {
    out.fillRange(0, _Estado.kCasillas, 0);
    return;
  }
  final previo = e.fijos[e.t - 1];
  final filaD = previo ~/ 10;
  final filaT = previo % 10;
  final nD = e.filaDec[filaD];
  final nT = e.filaTer[filaT];
  for (var f = 0; f < _Estado.kCasillas; f++) {
    if (nD == 0 || nT == 0) {
      out[f] = 0;
      continue;
    }
    final pD = e.transDec[filaD * 10 + (f ~/ 10)] / nD;
    final pT = e.transTer[filaT * 10 + (f % 10)] / nT;
    out[f] = pD * pT;
  }
}

void _pMarkovDecena2(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  if (e.t < 2) return;
  final ante = e.fijos[e.t - 2] ~/ 10;
  final prev = e.fijos[e.t - 1] ~/ 10;
  final estado = ante * 10 + prev;
  final n = e.filaDec2[estado];
  if (n >= 20) {
    for (var f = 0; f < _Estado.kCasillas; f++) {
      out[f] = e.transDec2[estado * 10 + (f ~/ 10)] / n + 1e-6 * e.total[f];
    }
    return;
  }
  // Sin muestra suficiente se vuelve al modelo de orden 1.
  _pMarkovDecena(e, out);
}

void _pCiclo(_Estado e, Float64List out, int salto) {
  out.fillRange(0, _Estado.kCasillas, 0);
  for (var j = 1; j <= 5 && e.t - j >= 0; j++) {
    final base = e.fijos[e.t - j];
    if (base < 0) continue;
    out[(base + salto) % _Estado.kCasillas] += 1 / j;
  }
}

void _pInverso(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  for (var j = 1; j <= 5 && e.t - j >= 0; j++) {
    final f = e.fijos[e.t - j];
    if (f < 0) continue;
    out[(f % 10) * 10 + (f ~/ 10)] += 1 / j;
  }
}

void _pEspejo(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  for (var j = 1; j <= 5 && e.t - j >= 0; j++) {
    final f = e.fijos[e.t - j];
    if (f < 0) continue;
    out[99 - f] += 1 / j;
  }
}

void _pVecino(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  for (var j = 1; j <= 3 && e.t - j >= 0; j++) {
    final f = e.fijos[e.t - j];
    if (f < 0) continue;
    out[(f + 1) % _Estado.kCasillas] += 1 / j;
    out[(f + 99) % _Estado.kCasillas] += 1 / j;
  }
}

int _sumaDigitos(int f) => (f ~/ 10) + (f % 10);

void _pSuma(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  if (e.t == 0) return;
  final objetivo = _sumaDigitos(e.fijos[e.t - 1]);
  for (var f = 0; f < _Estado.kCasillas; f++) {
    if (_sumaDigitos(f) == objetivo) out[f] = 1;
  }
}

void _pPar(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  if (e.t == 0) return;
  final f0 = e.fijos[e.t - 1];
  final d = (f0 ~/ 10) % 2;
  final t = (f0 % 10) % 2;
  for (var f = 0; f < _Estado.kCasillas; f++) {
    if ((f ~/ 10) % 2 == d && (f % 10) % 2 == t) out[f] = 1;
  }
}

void _pDocena(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  if (e.t == 0) return;
  final grupo = (e.fijos[e.t - 1] ~/ 10) ~/ 4;
  for (var f = 0; f < _Estado.kCasillas; f++) {
    if ((f ~/ 10) ~/ 4 == grupo) out[f] = 1;
  }
}

void _pDia(_Estado e, Float64List out, int ordenObjetivo) {
  final dia = _diaSemana(ordenObjetivo) * _Estado.kCasillas;
  for (var f = 0; f < _Estado.kCasillas; f++) {
    out[f] = e.cuentaDia[dia + f].toDouble();
  }
}

void _pMes(_Estado e, Float64List out, int ordenObjetivo) {
  final mes = _mes(ordenObjetivo) * _Estado.kCasillas;
  for (var f = 0; f < _Estado.kCasillas; f++) {
    out[f] = e.cuentaMes[mes + f].toDouble();
  }
}

void _pMarkovTerminal2(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  if (e.t < 2) return;
  final ante = e.fijos[e.t - 2] % 10;
  final prev = e.fijos[e.t - 1] % 10;
  final estado = ante * 10 + prev;
  final n = e.filaTer2[estado];
  if (n >= 20) {
    for (var f = 0; f < _Estado.kCasillas; f++) {
      out[f] = e.transTer2[estado * 10 + (f % 10)] / n;
    }
    return;
  }
  // Sin muestra suficiente se vuelve al modelo de orden 1.
  _pMarkovTerminal(e, out);
}

void _pCruce(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  if (e.t < 2) return;
  final ultimo = e.fijos[e.t - 1];
  final penultimo = e.fijos[e.t - 2];
  if (ultimo < 0 || penultimo < 0) return;
  out[(ultimo ~/ 10) * 10 + (penultimo % 10)] += 1;
  out[(penultimo ~/ 10) * 10 + (ultimo % 10)] += 1;
}

void _pArrastre(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  if (e.t == 0) return;
  final ultimo = e.fijos[e.t - 1];
  if (ultimo < 0) return;
  final d = ultimo ~/ 10;
  final ter = ultimo % 10;
  for (var f = 0; f < _Estado.kCasillas; f++) {
    final fd = f ~/ 10;
    final ft = f % 10;
    if (fd == d && ft == ter) {
      out[f] = 2; // el mismo número arrastra los dos dígitos
    } else if (fd == d || ft == ter) {
      out[f] = 1;
    }
  }
}

void _pBajada(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  if (e.t == 0) return;
  final ultimo = e.fijos[e.t - 1];
  if (ultimo < 0) return;
  final d = ((ultimo ~/ 10) + 9) % 10;
  final ter = ((ultimo % 10) + 9) % 10;
  out[d * 10 + ter] += 1;
}

int _raizDigital(int f) {
  final suma = _sumaDigitos(f);
  if (suma == 0) return 0;
  final resto = suma % 9;
  return resto == 0 ? 9 : resto;
}

void _pAntiSuma(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  if (e.t == 0) return;
  final objetivo = 18 - _sumaDigitos(e.fijos[e.t - 1]);
  for (var f = 0; f < _Estado.kCasillas; f++) {
    if (_sumaDigitos(f) == objetivo) out[f] = 1;
  }
}

void _pRaiz9(_Estado e, Float64List out) {
  out.fillRange(0, _Estado.kCasillas, 0);
  if (e.t == 0) return;
  final objetivo = _raizDigital(e.fijos[e.t - 1]);
  for (var f = 0; f < _Estado.kCasillas; f++) {
    if (_raizDigital(f) == objetivo) out[f] = 1;
  }
}

void _pSaltoValor(_Estado e, Float64List out, int salto) {
  out.fillRange(0, _Estado.kCasillas, 0);
  for (var j = 1; j <= 5 && e.t - j >= 0; j++) {
    final base = e.fijos[e.t - j];
    if (base < 0) continue;
    out[(base + salto) % _Estado.kCasillas] += 1 / j;
  }
}

typedef _Puntuador = void Function(_Estado e, Float64List out, int orden);

/// Une el catálogo con su implementación.
List<_Puntuador> _puntuadores() {
  final lista = <_Puntuador>[];
  for (final w in _ventanas) {
    lista.add((e, out, _) => _pFrecuencia(e, out, w));
  }
  lista.add((e, out, _) => _pAtraso(e, out));
  for (final w in <int>[30, 100]) {
    lista.add((e, out, _) => _pFrio(e, out, w));
  }
  lista.add((e, out, _) => _pMarkovDecena(e, out));
  lista.add((e, out, _) => _pMarkovTerminal(e, out));
  lista.add((e, out, _) => _pMarkovCombinado(e, out));
  lista.add((e, out, _) => _pMarkovDecena2(e, out));
  for (final s in _saltos) {
    lista.add((e, out, _) => _pCiclo(e, out, s));
  }
  lista.add((e, out, _) => _pInverso(e, out));
  lista.add((e, out, _) => _pEspejo(e, out));
  lista.add((e, out, _) => _pVecino(e, out));
  lista.add((e, out, _) => _pSuma(e, out));
  lista.add((e, out, _) => _pPar(e, out));
  lista.add((e, out, _) => _pDocena(e, out));
  lista.add((e, out, orden) => _pDia(e, out, orden));
  lista.add((e, out, orden) => _pMes(e, out, orden));
  lista.add((e, out, _) => _pMarkovTerminal2(e, out));
  lista.add((e, out, _) => _pCruce(e, out));
  lista.add((e, out, _) => _pArrastre(e, out));
  lista.add((e, out, _) => _pBajada(e, out));
  lista.add((e, out, _) => _pAntiSuma(e, out));
  lista.add((e, out, _) => _pRaiz9(e, out));
  for (final salto in _saltosValor) {
    lista.add((e, out, _) => _pSaltoValor(e, out, salto));
  }
  return lista;
}

// --- conteo ---------------------------------------------------------------

class _Conteo {
  int cortes = 0;
  int c1 = 0;
  int c3 = 0;
  int c10 = 0;

  int cortesConf = 0;
  int c1Conf = 0;
  int c10Conf = 0;
}

/// Selecciona los índices de los `k` fijos con mayor puntuación.
///
/// Inserción directa sobre un arreglo pequeño: para k = 10 es más rápido que
/// ordenar los cien.
void _mejores(Float64List puntos, int k, Int32List destino) {
  var ocupados = 0;
  for (var f = 0; f < puntos.length; f++) {
    final valor = puntos[f];
    if (ocupados == k && valor <= puntos[destino[k - 1]]) continue;
    var pos = ocupados < k ? ocupados : k - 1;
    while (pos > 0 && puntos[destino[pos - 1]] < valor) {
      destino[pos] = destino[pos - 1];
      pos--;
    }
    destino[pos] = f;
    if (ocupados < k) ocupados++;
  }
}

/// Corre el buscador sobre las series dadas.
///
/// Es determinista: mismas series y misma configuración dan el mismo resultado.
ResultadoBusqueda buscarMetodos(
  List<SerieFijos> series, {
  ConfiguracionBusqueda config = const ConfiguracionBusqueda(),
}) {
  final catalogo = catalogoHipotesis();
  final puntuadores = _puntuadores();
  // Si las dos listas se desalinean, cada hipótesis se mediría con la fórmula
  // de otra y el resultado sería basura silenciosa. `assert` desaparece en
  // release, así que se comprueba de verdad.
  if (catalogo.length != puntuadores.length) {
    throw StateError(
      'catálogo y puntuadores desalineados: '
      '${catalogo.length} vs ${puntuadores.length}',
    );
  }

  final conteos = List<_Conteo>.generate(catalogo.length, (_) => _Conteo());
  final puntos = Float64List(_Estado.kCasillas);
  final mejores = Int32List(10);

  var seriesUsadas = 0;
  var cortes = 0;
  var cortesConf = 0;

  final lista = config.maxSeries > 0 && config.maxSeries < series.length
      ? series.take(config.maxSeries).toList()
      : series;

  for (final serie in lista) {
    final largo = serie.longitud;
    if (largo <= config.calentamiento + 20) continue;

    // Primer corte que cae dentro de la ventana.
    var inicio = config.calentamiento;
    while (inicio < largo && config.ventana.esAnterior(serie.anios[inicio])) {
      inicio++;
    }
    // Último corte que cae dentro de la ventana.
    var hasta = largo;
    while (hasta > inicio && config.ventana.esPosterior(serie.anios[hasta - 1])) {
      hasta--;
    }
    if (hasta - inicio < 40) continue;
    seriesUsadas++;

    final estado = _Estado(fijos: serie.fijos, ordenes: serie.ordenes);
    // Todo lo anterior a la ventana entra igual: es historia que el modelo
    // puede usar, aunque no se le pidan aciertos ahí.
    for (var i = 0; i < inicio; i++) {
      estado.incorporar(i);
    }

    final desde = inicio;
    if (config.maxCortes > 0 && desde + config.maxCortes < hasta) {
      hasta = desde + config.maxCortes;
    }
    final totalCortes = hasta - desde;
    final corteDivision =
        desde + (totalCortes * config.fraccionDescubrimiento).round();

    final paso = config.paso < 1 ? 1 : config.paso;

    for (var t = desde; t < hasta; t++) {
      if ((t - desde) % paso != 0) {
        estado.incorporar(t);
        continue;
      }

      final real = serie.fijos[t];
      final ordenObjetivo = serie.ordenes[t];
      final esDescubrimiento = t < corteDivision;

      // Los cortes se cuentan una vez por sorteo, no una por hipótesis: es la
      // muestra real de la ventana.
      if (esDescubrimiento) {
        cortes++;
      } else {
        cortesConf++;
      }

      for (var h = 0; h < catalogo.length; h++) {
        puntos.fillRange(0, _Estado.kCasillas, 0);
        puntuadores[h](estado, puntos, ordenObjetivo);
        _mejores(puntos, 10, mejores);

        final conteo = conteos[h];
        final enUno = mejores[0] == real;
        final enTres = enUno ||
            mejores[1] == real ||
            mejores[2] == real;
        var enDiez = enTres;
        if (!enDiez) {
          for (var j = 3; j < 10; j++) {
            if (mejores[j] == real) {
              enDiez = true;
              break;
            }
          }
        }

        if (esDescubrimiento) {
          conteo.cortes++;
          if (enUno) conteo.c1++;
          if (enTres) conteo.c3++;
          if (enDiez) conteo.c10++;
        } else {
          conteo.cortesConf++;
          if (enUno) conteo.c1Conf++;
          if (enDiez) conteo.c10Conf++;
        }
      }

      estado.incorporar(t);
    }
  }

  // p-valores del descubrimiento (primer fijo) para corregir por FDR.
  final crudos = <_Crudo>[];
  for (var h = 0; h < catalogo.length; h++) {
    final conteo = conteos[h];
    if (conteo.cortes < 100) continue;
    final p1 = pValorTasa(conteo.c1, conteo.cortes, 0.01);
    final p3 = pValorTasa(conteo.c3, conteo.cortes, 0.03);
    final p10 = pValorTasa(conteo.c10, conteo.cortes, 0.10);
    crudos.add(_Crudo(h, 1, p1));
    crudos.add(_Crudo(h, 3, p3));
    crudos.add(_Crudo(h, 10, p10));
  }

  // Benjamini-Hochberg sobre todas las pruebas (hipótesis × endpoints).
  final ordenados = List<_Crudo>.from(crudos)
    ..sort((a, b) => a.p.compareTo(b.p));
  final q = <_Crudo, double>{};
  var anterior = 1.0;
  for (var i = ordenados.length - 1; i >= 0; i--) {
    final valor = math.min(anterior, ordenados[i].p * ordenados.length / (i + 1));
    q[ordenados[i]] = valor.clamp(0.0, 1.0);
    anterior = q[ordenados[i]]!;
  }

  double qDe(int h, int endpoint) {
    for (final entrada in q.entries) {
      if (entrada.key.h == h && entrada.key.endpoint == endpoint) {
        return entrada.value;
      }
    }
    return 1;
  }

  final candidatos = <Candidato>[];
  for (var h = 0; h < catalogo.length; h++) {
    final conteo = conteos[h];
    if (conteo.cortes < 100) continue;
    final z1 = zDeTasa(conteo.c1, conteo.cortes, 0.01);
    final z10 = zDeTasa(conteo.c10, conteo.cortes, 0.10);
    final z1Conf = conteo.cortesConf == 0
        ? 0.0
        : zDeTasa(conteo.c1Conf, conteo.cortesConf, 0.01);
    final z10Conf = conteo.cortesConf == 0
        ? 0.0
        : zDeTasa(conteo.c10Conf, conteo.cortesConf, 0.10);

    // El q que se publica es el del mejor endpoint de esa hipótesis.
    var mejorQ = qDe(h, 1);
    var mejorP = pValorTasa(conteo.c1, conteo.cortes, 0.01);
    final q10 = qDe(h, 10);
    if (q10 < mejorQ) {
      mejorQ = q10;
      mejorP = pValorTasa(conteo.c10, conteo.cortes, 0.10);
    }

    candidatos.add(
      Candidato(
        hipotesis: catalogo[h],
        cortes: conteo.cortes,
        aciertos1: conteo.c1,
        aciertos3: conteo.c3,
        aciertos10: conteo.c10,
        cortesConfirmacion: conteo.cortesConf,
        aciertos1Confirmacion: conteo.c1Conf,
        aciertos10Confirmacion: conteo.c10Conf,
        z1: z1,
        p1: mejorP,
        q1: mejorQ,
        z10: z10,
        z1Confirmacion: z1Conf,
        z10Confirmacion: z10Conf,
      ),
    );
  }

  candidatos.sort((a, b) => a.p1.compareTo(b.p1));

  return ResultadoBusqueda(
    candidatos: candidatos,
    cortes: cortes,
    cortesConfirmacion: cortesConf,
    hipotesis: catalogo.length,
    pruebas: crudos.length,
    series: seriesUsadas,
    fraccionDescubrimiento: config.fraccionDescubrimiento,
    ventana: config.ventana,
  );
}

class _Crudo {
  const _Crudo(this.h, this.endpoint, this.p);
  final int h;
  final int endpoint;
  final double p;

  @override
  bool operator ==(Object other) =>
      other is _Crudo && other.h == h && other.endpoint == endpoint;

  @override
  int get hashCode => h * 31 + endpoint;
}
