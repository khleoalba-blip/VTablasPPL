/// El asesor: estudia con todas las herramientas de la app y propone la jugada.
///
/// No inventa una fórmula nueva. Junta lo que ya calcula cada pantalla
/// —convergencia de los cinco métodos, puntaje FFG, fijos críticos, frecuencia,
/// atraso, racha corta, decena y terminal dominantes, cuadrante dominante y
/// cuadrante medido, y el color dominante de las reglas— y cuenta cuántas
/// fuentes independientes coinciden en cada fijo.
///
/// Dos cosas lo mantienen honesto:
///
/// - Un fijo que aparece en muchas listas **no es más probable** que otro: el
///   sorteo es una urna justa y eso está medido en la app. Lo que cambia es la
///   justificación, no la probabilidad.
/// - La cantidad de fijos no la elige el estudio, la elige la cuenta: con un
///   capital y una meta, la cobertura que maximiza la probabilidad de llegar es
///   `n* = ⌊p·C/T⌋` (ver `plan.dart`). El asesor solo decide *cuáles*.
library;

import 'dart:ui' show Color;

import '../models/sorteo.dart';
import 'estadisticas.dart';
import 'medidas_vivas.dart';
import 'plan.dart';
import 'prediccion.dart';

/// Una fuente del estudio: de dónde salió el voto y cuánto pesa.
///
/// El peso solo desempata entre fijos que coinciden en la misma cantidad de
/// listas; lo que manda es cuántas fuentes lo nombran.
class FuenteAsesor {
  const FuenteAsesor(this.nombre, this.peso, this.detalle);

  final String nombre;
  final double peso;

  /// Qué mira esta fuente, para mostrarlo en la pantalla.
  final String detalle;

  static const List<FuenteAsesor> todas = <FuenteAsesor>[
    FuenteAsesor('Convergencia', 3, 'los cinco métodos de la pestaña'),
    FuenteAsesor('Puntaje FFG', 2, 'el ranking de Análisis'),
    FuenteAsesor('Frecuencia', 1.5, 'los más salidos del turno'),
    FuenteAsesor('Atraso', 1, 'los que hace más tiempo no salen'),
    FuenteAsesor('Decena dominante', 1, 'la decena más salida'),
    FuenteAsesor('Terminal dominante', 1, 'la terminal más salida'),
    FuenteAsesor('Cuadrante dominante', 1, 'el cuarto del tablero con más salidas'),
    FuenteAsesor('Fijos críticos', 1.2, 'los que FFG marca fuera de rango'),
    FuenteAsesor('Racha corta', 1.1, 'los más salidos en los últimos 50'),
    FuenteAsesor('Color dominante', 0.9, 'el color más salido en los últimos 60'),
    FuenteAsesor('Cuadrante medido', 1.1, 'el cuadrante que la medición sostiene'),
  ];
}

/// Un fijo con su puntaje y las razones que lo sostienen.
class FijoAsesorado {
  const FijoAsesorado({
    required this.fijo,
    required this.puntaje,
    required this.razones,
  });

  final int fijo;
  final double puntaje;

  /// Una línea por fuente que lo incluyó, con su posición.
  final List<String> razones;

  int get fuentes => razones.length;

  String get etiqueta => fijo.toString().padLeft(2, '0');
}

/// Resultado del estudio completo.
class JugadaAsesorada {
  const JugadaAsesorada({
    required this.ranking,
    required this.fuentes,
    required this.periodo,
    required this.totalSorteos,
    required this.decena,
    required this.terminal,
    required this.cuadrante,
    this.detalleFuentes = const <String>[],
    this.cuadranteVentana = 30,
    this.cuadranteZ = 0,
    this.corte = 1,
  });

  /// Los cien fijos ordenados por consenso (los que no recibieron voto van al
  /// final con 0).
  final List<FijoAsesorado> ranking;

  /// Cuántas fuentes se usaron.
  final int fuentes;

  /// Nombres de las fuentes que efectivamente votaron.
  final List<String> detalleFuentes;

  /// Desde/hasta de la serie estudiada.
  final String periodo;

  final int totalSorteos;
  final int? decena;
  final int? terminal;
  final int? cuadrante;

  /// Ventana con la que se midió el cuadrante y su z sobre el azar.
  final int cuadranteVentana;
  final double cuadranteZ;

  /// Cuántos fijos sostienen tres fuentes o más (el corte del estudio).
  final int corte;

  bool get vacio => ranking.isEmpty || ranking.first.puntaje <= 0;

  List<FijoAsesorado> get top => ranking.take(10).toList();

  /// Los que el estudio sostiene: por encima del corte de consenso.
  List<FijoAsesorado> get recomendados => ranking.take(corte).toList();

  /// Cuántas de las fuentes ponen al primer fijo en su lista.
  int get consenso => ranking.isEmpty ? 0 : ranking.first.fuentes;

  /// Del 0 al 1: qué parte de las fuentes apoya al primer fijo.
  double get confianza => fuentes == 0 ? 0 : consenso / fuentes;

  String get fuerza {
    if (confianza >= 0.6) return 'alta';
    if (confianza >= 0.4) return 'media';
    return 'baja';
  }

  static const JugadaAsesorada vacia = JugadaAsesorada(
    ranking: <FijoAsesorado>[],
    fuentes: 0,
    periodo: '—',
    totalSorteos: 0,
    decena: null,
    terminal: null,
    cuadrante: null,
  );
}

/// La jugada concreta: los fijos que pide la cuenta y cuánto va en cada uno.
class PlanJugada {
  const PlanJugada({
    required this.fijos,
    required this.capital,
    required this.meta,
    required this.pago,
    required this.porFijo,
    required this.premio,
    required this.probabilidad,
    required this.cota,
    required this.fuertes,
  });

  /// Fijos a jugar, en orden de consenso.
  final List<int> fijos;

  final double capital;
  final double meta;
  final double pago;
  final double porFijo;
  final double premio;

  /// Probabilidad de llegar a la meta con esta cobertura, en porcentaje.
  final double probabilidad;

  /// Cota teórica `capital/meta`, en porcentaje.
  final double cota;

  /// Cuántos de los fijos elegidos tienen tres fuentes o más.
  final int fuertes;

  bool get sinJugada => fijos.isEmpty || porFijo <= 0;

  int get cantidad => fijos.length;

  List<String> get etiquetas =>
      <String>[for (final f in fijos) f.toString().padLeft(2, '0')];

  static const PlanJugada nada = PlanJugada(
    fijos: <int>[],
    capital: 0,
    meta: 0,
    pago: 0,
    porFijo: 0,
    premio: 0,
    probabilidad: 0,
    cota: 0,
    fuertes: 0,
  );
}

/// La jugada que deja el mejor resultado posible con ese capital y esa meta.
///
/// La cobertura sale de la cuenta exacta (`techoParaMeta`); el orden de los
/// fijos sale del estudio. Si el estudio sostiene menos fijos de los que pide la
/// cuenta, se completan con los siguientes del ranking: cubrir más no mejora la
/// probabilidad de llegar, pero reparte el mismo capital entre más casillas.
PlanJugada planDeJugada({
  required JugadaAsesorada asesor,
  required double capital,
  required double meta,
  required double pago,
}) {
  if (asesor.vacio || capital <= 0 || meta <= 0 || capital >= meta) {
    return PlanJugada.nada;
  }

  final techo = techoParaMeta(capital: capital, meta: meta, pago: pago);
  final cuantos = techo.fijos.clamp(1, 100);
  final elegidos = asesor.ranking.take(cuantos).toList();
  if (elegidos.isEmpty) return PlanJugada.nada;

  return PlanJugada(
    fijos: <int>[for (final f in elegidos) f.fijo],
    capital: capital,
    meta: meta,
    pago: pago,
    porFijo: capital / elegidos.length,
    premio: capital / elegidos.length * pago,
    probabilidad: techo.probabilidad,
    cota: techo.cota,
    fuertes: elegidos.where((f) => f.fuentes >= 3).length,
  );
}

/// Estudia la serie y devuelve el ranking por consenso.
JugadaAsesorada asesorar({
  required List<Sorteo> datos,
  required String estado,
  required String turno,
  bool secuencia1 = false,
  Convergencia? convergencia,
  Color? Function(String fijo)? colorDe,
}) {
  final registros = datos
      .where((s) => s.state == estado && s.draw == turno)
      .toList()
    ..sort((a, b) => a.orden.compareTo(b.orden));
  if (registros.length < 300) return JugadaAsesorada.vacia;

  final puntos = <int, double>{};
  final razones = <int, List<String>>{};
  final usadas = <String>[];

  void aportar(List<int> lista, FuenteAsesor fuente, {String? nota}) {
    final limpia = <int>[];
    for (final fijo in lista) {
      if (fijo < 0 || fijo > 99) continue;
      if (!limpia.contains(fijo)) limpia.add(fijo);
    }
    if (limpia.isEmpty) return;
    usadas.add(nota == null ? fuente.nombre : '${fuente.nombre} · $nota');
    final tope = limpia.length > 10 ? 10 : limpia.length;
    for (var i = 0; i < tope; i++) {
      final fijo = limpia[i];
      puntos[fijo] = (puntos[fijo] ?? 0) + fuente.peso * (tope - i) / tope;
      (razones[fijo] ??= <String>[]).add('${fuente.nombre} #${i + 1}');
    }
  }

  // 1. Convergencia de los cinco métodos. Si la pantalla ya la calculó, se
  // reusa: recalcularla sobre 66 000 sorteos se nota.
  final Convergencia motor = convergencia ??
      MotorPrediccion(datos: datos).calcular(
        estado: estado,
        turno: turno,
        tamanios: MotorPrediccion.tamanios(conSecuencia1: secuencia1),
      );
  aportar(
    <int>[for (final f in motor.top) f.fijo],
    FuenteAsesor.todas[0],
  );

  final analisis = AnalisisEstadistico.calcular(registros);
  if (analisis.vacio) return JugadaAsesorada.vacia;

  // 2-3. Puntaje FFG y fijos críticos: los dos rankings de Análisis.
  aportar(
    <int>[for (final f in analisis.topPuntaje) f.fijo],
    FuenteAsesor.todas[1],
  );
  aportar(
    <int>[for (final f in analisis.fijosCriticos.take(10)) f.fijo],
    FuenteAsesor.todas[7],
  );

  // 4-5. Frecuencia y atraso del turno.
  aportar(
    <int>[
      for (final f in (analisis.fijos.toList()
            ..sort((a, b) => b.veces.compareTo(a.veces)))
          .take(10))
        f.fijo,
    ],
    FuenteAsesor.todas[2],
  );
  aportar(
    <int>[
      for (final f in (analisis.fijos.toList()
            ..sort((a, b) => b.atraso.compareTo(a.atraso)))
          .take(10))
        f.fijo,
    ],
    FuenteAsesor.todas[3],
  );

  // 6-7. Decena y terminal dominantes. En vez de votar por filas y columnas
  // enteras —que repartiría votos a medio tablero—, la decena dominante nombra
  // sus fijos en el orden de las terminales más salidas, y la terminal
  // dominante hace lo mismo con las decenas. El cruce de las dos queda primero.
  final vecesDe = <int, int>{
    for (final f in analisis.fijos) f.fijo: f.veces,
  };

  /// Ordena una lista de fijos por sus salidas en la serie (y por número, a
  /// igualdad). Así una fuente que nombra un bloque —un cuadrante, un color—
  /// vota por lo más salido dentro del bloque, no por los primeros números.
  List<int> porSalidas(List<int> lista) => lista.toList()
    ..sort((a, b) {
      final porVeces = (vecesDe[b] ?? 0).compareTo(vecesDe[a] ?? 0);
      return porVeces != 0 ? porVeces : a.compareTo(b);
    });

  final decenasOrden = analisis.decenas.toList()
    ..sort((a, b) => b.veces.compareTo(a.veces));
  final terminalesOrden = analisis.terminales.toList()
    ..sort((a, b) => b.veces.compareTo(a.veces));

  final decenaDominante =
      decenasOrden.isEmpty ? null : decenasOrden.first.digito;
  final terminalDominante =
      terminalesOrden.isEmpty ? null : terminalesOrden.first.digito;

  if (decenaDominante != null && terminalesOrden.isNotEmpty) {
    aportar(
      <int>[for (final t in terminalesOrden) decenaDominante * 10 + t.digito],
      FuenteAsesor.todas[4],
    );
  }
  if (terminalDominante != null && decenasOrden.isNotEmpty) {
    aportar(
      <int>[for (final d in decenasOrden) d.digito * 10 + terminalDominante],
      FuenteAsesor.todas[5],
    );
  }

  // 8. Cuadrante dominante de la convergencia: votan sus 25 fijos, pero solo
  // cuentan al final porque un cuadrante es un cuarto del tablero.
  if (motor.cuadranteDominante >= 1) {
    aportar(
      porSalidas(_fijosDelCuadrante(motor.cuadranteDominante)),
      FuenteAsesor.todas[6],
    );
  }

  // 9. Racha corta: lo más salido en los últimos 50 sorteos del turno. Es otra
  // ventana de la misma serie, no otra promesa: mide el momento, no el futuro.
  if (registros.length > 50) {
    final conteo = <int, int>{};
    for (final sorteo in registros.sublist(registros.length - 50)) {
      final fijo = sorteo.fijos.isEmpty ? null : int.tryParse(sorteo.fijos.first);
      if (fijo == null) continue;
      conteo[fijo] = (conteo[fijo] ?? 0) + 1;
    }
    final orden = conteo.entries.toList()
      ..sort((a, b) {
        final porVeces = b.value.compareTo(a.value);
        return porVeces != 0 ? porVeces : a.key.compareTo(b.key);
      });
    aportar(<int>[for (final e in orden.take(10)) e.key], FuenteAsesor.todas[8]);
  }

  // 10. Color dominante: el color con más salidas en los últimos 60 sorteos,
  // según las reglas de color del usuario. Sin reglas no vota.
  if (colorDe != null && registros.length > 60) {
    final colores = <int, int>{};
    for (final sorteo in registros.sublist(registros.length - 60)) {
      final fijo = sorteo.fijos.isEmpty ? null : sorteo.fijos.first;
      if (fijo == null) continue;
      final color = colorDe(fijo.padLeft(2, '0'));
      if (color == null) continue;
      final clave = color.toARGB32();
      colores[clave] = (colores[clave] ?? 0) + 1;
    }
    if (colores.isNotEmpty) {
      final dominante = (colores.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value)))
          .first
          .key;
      final delColor = porSalidas(<int>[
        for (final f in analisis.fijos)
          if (colorDe(f.fijo.toString().padLeft(2, '0'))?.toARGB32() ==
              dominante)
            f.fijo,
      ]);
      aportar(delColor, FuenteAsesor.todas[9]);
    }
  }

  // 11. Cuadrante medido: en vez de suponer que la ventana de 30 sorteos es la
  // buena, se prueban cinco y se usa la que mejor rindió. Si ninguna supera el
  // azar, igual vota la de 30: es la que la app muestra siempre.
  final serieFijos = <int>[
    for (final sorteo in registros)
      if (sorteo.fijos.isNotEmpty) int.tryParse(sorteo.fijos.first) ?? -1,
  ]..removeWhere((f) => f < 0);

  var ventana = 30;
  var z = 0.0;
  if (serieFijos.length > 120) {
    final medidas = medirCuadrantes(serieFijos);
    for (final medida in medidas) {
      if (medida.acierto > 25 && medida.z > z) {
        z = medida.z;
        ventana = medida.ventana;
      }
    }
    final conteo = List<int>.filled(4, 0);
    for (var i = serieFijos.length - ventana; i < serieFijos.length; i++) {
      if (i < 0) continue;
      conteo[MotorPrediccion.cuadranteDe(serieFijos[i]) - 1]++;
    }
    var cuadrante = 1;
    for (var q = 2; q <= 4; q++) {
      if (conteo[q - 1] > conteo[cuadrante - 1]) cuadrante = q;
    }
    if (conteo[cuadrante - 1] > 0) {
      aportar(
        porSalidas(_fijosDelCuadrante(cuadrante)),
        FuenteAsesor.todas[10],
        nota: '$ventana sorteos',
      );
    }
  }

  // Los cien fijos: primero los que coinciden en más fuentes y, a igualdad,
  // los de más peso. Así la lista se lee de mayor a menor consenso.
  final ranking = <FijoAsesorado>[
    for (var f = 0; f < 100; f++)
      FijoAsesorado(
        fijo: f,
        puntaje: puntos[f] ?? 0,
        razones: razones[f] ?? const <String>[],
      ),
  ]..sort((a, b) {
      final porFuentes = b.fuentes.compareTo(a.fuentes);
      if (porFuentes != 0) return porFuentes;
      final porPeso = b.puntaje.compareTo(a.puntaje);
      return porPeso != 0 ? porPeso : a.fijo.compareTo(b.fijo);
    });

  final corte = _corteDe(ranking);

  return JugadaAsesorada(
    ranking: ranking,
    fuentes: usadas.length,
    detalleFuentes: usadas,
    periodo: '${registros.first.date} a ${registros.last.date}',
    totalSorteos: registros.length,
    decena: decenaDominante,
    terminal: terminalDominante,
    cuadrante: motor.cuadranteDominante,
    cuadranteVentana: ventana,
    cuadranteZ: z,
    corte: corte,
  );
}

/// Los 25 fijos de un cuadrante del tablero (1 a 4).
List<int> _fijosDelCuadrante(int cuadrante) => <int>[
      for (var f = 0; f < 100; f++)
        if (MotorPrediccion.cuadranteDe(f) == cuadrante) f,
    ];

/// Dónde corta el estudio: los que tienen tres fuentes o más, con techo de 12.
/// Si nadie llega a tres, se conforma con los de dos.
int _corteDe(List<FijoAsesorado> ranking) {
  final tres = ranking.where((f) => f.fuentes >= 3).length;
  if (tres >= 1) return tres > 12 ? 12 : tres;
  final dos = ranking.where((f) => f.fuentes >= 2).length;
  if (dos >= 1) return dos > 12 ? 12 : dos;
  return 1;
}
