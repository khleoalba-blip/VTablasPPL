/// El asesor: estudia con todas las herramientas de la app y propone jugadas.
///
/// No inventa una fórmula nueva. Junta lo que ya calcula cada pantalla
/// —convergencia de los cinco métodos, puntaje FFG, frecuencia, atraso, decena y
/// terminal dominantes y cuadrante dominante— y cuenta cuántas fuentes
/// independientes coinciden en cada fijo. Un fijo que aparece en muchas listas
/// no es más probable que otro (el sorteo es una urna justa y eso está medido),
/// pero sí es el que la app puede justificar con sus propios números.
library;

import '../models/sorteo.dart';
import 'estadisticas.dart';
import 'prediccion.dart';

/// Una fuente del estudio: de dónde salió el voto y cuánto pesa.
///
/// El peso solo desempata entre fijos que coinciden en la misma cantidad de
/// listas; lo que manda es cuántas fuentes lo nombran.
class FuenteAsesor {
  const FuenteAsesor(this.nombre, this.peso);

  final String nombre;
  final double peso;

  static const List<FuenteAsesor> todas = <FuenteAsesor>[
    FuenteAsesor('Convergencia', 3),
    FuenteAsesor('Puntaje FFG', 2),
    FuenteAsesor('Frecuencia', 1.5),
    FuenteAsesor('Atraso', 1),
    FuenteAsesor('Decena dominante', 1),
    FuenteAsesor('Terminal dominante', 1),
    FuenteAsesor('Cuadrante dominante', 1),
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
  });

  /// Los cien fijos ordenados por consenso (los que no recibieron voto van al
  /// final con 0).
  final List<FijoAsesorado> ranking;

  /// Cuántas fuentes se usaron.
  final int fuentes;

  /// Desde/hasta de la serie estudiada.
  final String periodo;

  final int totalSorteos;
  final int? decena;
  final int? terminal;
  final int? cuadrante;

  bool get vacio => ranking.isEmpty || ranking.first.puntaje <= 0;

  List<FijoAsesorado> get top => ranking.take(10).toList();

  /// Cuántas de las fuentes ponen al primer fijo en su lista.
  int get consenso => ranking.isEmpty ? 0 : ranking.first.fuentes;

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

/// Estudia la serie y devuelve el ranking por consenso.
JugadaAsesorada asesorar({
  required List<Sorteo> datos,
  required String estado,
  required String turno,
  bool secuencia1 = false,
  Convergencia? convergencia,
}) {
  final registros = datos
      .where((s) => s.state == estado && s.draw == turno)
      .toList()
    ..sort((a, b) => a.orden.compareTo(b.orden));
  if (registros.length < 300) return JugadaAsesorada.vacia;

  final puntos = <int, double>{};
  final razones = <int, List<String>>{};
  var fuentesUsadas = 0;

  void aportar(List<int> lista, FuenteAsesor fuente) {
    if (lista.isEmpty) return;
    fuentesUsadas++;
    final tope = lista.length > 10 ? 10 : lista.length;
    for (var i = 0; i < tope; i++) {
      final fijo = lista[i];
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

  // 2-4. Puntaje, frecuencia y atraso de los fijos.
  aportar(
    <int>[for (final f in analisis.topPuntaje) f.fijo],
    FuenteAsesor.todas[1],
  );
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

  // 5-6. Decena y terminal dominantes. En vez de votar por filas y columnas
  // enteras —que repartiría votos a medio tablero—, la decena dominante nombra
  // sus fijos en el orden de las terminales más salidas, y la terminal
  // dominante hace lo mismo con las decenas. El cruce de las dos queda primero.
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

  // 7. Cuadrante dominante de la convergencia: votan sus 25 fijos, pero solo
  // cuentan al final porque un cuadrante es un cuarto del tablero.
  if (motor.cuadranteDominante >= 1) {
    final q = motor.cuadranteDominante;
    aportar(
      <int>[
        for (var f = 0; f < 100; f++)
          if (MotorPrediccion.cuadranteDe(f) == q) f,
      ],
      FuenteAsesor.todas[6],
    );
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

  return JugadaAsesorada(
    ranking: ranking,
    fuentes: fuentesUsadas,
    periodo: '${registros.first.date} a ${registros.last.date}',
    totalSorteos: registros.length,
    decena: decenaDominante,
    terminal: terminalDominante,
    cuadrante: motor.cuadranteDominante,
  );
}
