/// El pensador: las ventanas y los estudios con los que el asesor mira el
/// historial antes de proponer una jugada.
///
/// Un bolitero no estudia un solo corte: mira los últimos meses, lo que va del
/// año, lo que pasó en los años anteriores en este mismo mes y en esta misma
/// semana, y el historial entero. Además sigue los dígitos por posición
/// (centena, decena, terminal), los dobles y la charada del último fijo.
///
/// Todo se calcula sobre los datos del momento: la app agrega sorteos cada día
/// y el estudio se rehace cuando cambia la base. Nada de fotos guardadas.
///
/// La honestidad no cambia: esto ordena la justificación de una jugada, no la
/// probabilidad. Cada sorteo sigue siendo una urna justa.
library;

import '../models/sorteo.dart';
import 'estadisticas.dart';

/// Las ventanas con las que se mira el historial.
enum Horizonte {
  tresMeses('Últimos 3 meses'),
  anioActual('Año actual'),
  medio('3 a 5 años'),
  completo('Historial completo');

  const Horizonte(this.etiqueta);

  final String etiqueta;
}

/// Los sorteos de una ventana, contados desde el último sorteo de la serie.
///
/// «Año actual» es el año del último sorteo, no el del reloj: si la base quedó
/// un día atrás, el corte sigue siendo el año que se está jugando.
List<Sorteo> ventanaDe(List<Sorteo> serie, Horizonte horizonte) {
  if (serie.isEmpty) return const <Sorteo>[];
  final ultimo = serie.last.fecha;
  if (ultimo == null) return serie;

  DateTime? desde;
  switch (horizonte) {
    case Horizonte.tresMeses:
      desde = DateTime(ultimo.year, ultimo.month - 3, ultimo.day);
      break;
    case Horizonte.anioActual:
      desde = DateTime(ultimo.year, 1, 1);
      break;
    case Horizonte.medio:
      desde = DateTime(ultimo.year - 5, 1, 1);
      break;
    case Horizonte.completo:
      desde = null;
      break;
  }

  if (desde == null) return serie;
  return <Sorteo>[
    for (final sorteo in serie)
      if (sorteo.fecha != null && !sorteo.fecha!.isBefore(desde)) sorteo,
  ];
}

/// El estudio de los dígitos de una serie: qué decenas y qué terminales son las
/// que más salen, con el atraso de cada una.
class EstudioDigitos {
  const EstudioDigitos({
    required this.total,
    required this.decenas,
    required this.terminales,
  });

  /// Sorteos que entraron al estudio.
  final int total;

  /// Las diez decenas, de la que más sale a la que menos.
  final List<AnalisisPosicion> decenas;

  /// Las diez terminales, de la que más sale a la que menos.
  final List<AnalisisPosicion> terminales;

  bool get vacio => total == 0;

  int? get decena => decenas.isEmpty ? null : decenas.first.digito;

  int? get terminal => terminales.isEmpty ? null : terminales.first.digito;

  /// El cruce de las posiciones, en orden: primero la decena y la terminal más
  /// salidas, después sus vecinas.
  ///
  /// No se vota medio tablero: se cruzan las cuatro decenas y las cinco
  /// terminales de arriba, ordenadas por la suma de sus puestos.
  List<int> get fijos {
    final d = <int>[for (final p in decenas.take(4)) p.digito];
    final t = <int>[for (final p in terminales.take(5)) p.digito];
    final cruces = <(int, int, int)>[
      for (var i = 0; i < d.length; i++)
        for (var j = 0; j < t.length; j++) (i + j, i, j),
    ]..sort((a, b) {
        final porPuesto = a.$1.compareTo(b.$1);
        if (porPuesto != 0) return porPuesto;
        final porDecena = a.$2.compareTo(b.$2);
        return porDecena != 0 ? porDecena : a.$3.compareTo(b.$3);
      });
    final salida = <int>[];
    for (final (_, i, j) in cruces) {
      final fijo = d[i] * 10 + t[j];
      if (!salida.contains(fijo)) salida.add(fijo);
    }
    return salida;
  }

  /// Las dos posiciones en una línea, para mostrar en la pantalla.
  String get resumen {
    if (vacio) return 'sin sorteos';
    return 'decena ${decena ?? '—'}, terminal ${terminal ?? '—'}';
  }
}

/// Estudia los dígitos por posición de una serie.
///
/// Se ordena por salidas y, a igualdad, por atraso: lo que más salió primero y,
/// entre los empatados, lo que hace más tiempo que no sale.
EstudioDigitos estudiarDigitos(List<Sorteo> serie) {
  final analisis = AnalisisEstadistico.calcular(serie);
  if (analisis.vacio) {
    return const EstudioDigitos(
      total: 0,
      decenas: <AnalisisPosicion>[],
      terminales: <AnalisisPosicion>[],
    );
  }
  int comparar(AnalisisPosicion a, AnalisisPosicion b) {
    final porVeces = b.veces.compareTo(a.veces);
    if (porVeces != 0) return porVeces;
    final porAtraso = b.atraso.compareTo(a.atraso);
    return porAtraso != 0 ? porAtraso : a.digito.compareTo(b.digito);
  }

  return EstudioDigitos(
    total: analisis.total,
    decenas: analisis.decenas.toList()..sort(comparar),
    terminales: analisis.terminales.toList()..sort(comparar),
  );
}

/// El mismo mes en los años anteriores.
///
/// Es el estudio que hace el bolitero con el calendario en la mano: qué pasó en
/// enero de los años que ya se jugaron.
List<Sorteo> mesDeAnios(
  List<Sorteo> serie,
  int mes,
  int anioActual,
) =>
    <Sorteo>[
      for (final sorteo in serie)
        if (sorteo.fecha != null &&
            sorteo.fecha!.month == mes &&
            sorteo.fecha!.year < anioActual)
          sorteo,
    ];

/// La semana del año, contada de domingo a domingo.
int semanaDelAnio(DateTime fecha) {
  final primero = DateTime(fecha.year, 1, 1);
  // La semana 0 es la que contiene el 1 de enero, aunque empiece en diciembre.
  final domingoDelPrimero =
      primero.subtract(Duration(days: primero.weekday % 7));
  final domingo = fecha.subtract(Duration(days: fecha.weekday % 7));
  return domingo.difference(domingoDelPrimero).inDays ~/ 7;
}

/// La misma semana del año en los años anteriores.
List<Sorteo> semanaDeAnios(
  List<Sorteo> serie,
  DateTime referencia,
) {
  final semana = semanaDelAnio(referencia);
  return <Sorteo>[
    for (final sorteo in serie)
      if (sorteo.fecha != null &&
          sorteo.fecha!.year < referencia.year &&
          semanaDelAnio(sorteo.fecha!) == semana)
        sorteo,
  ];
}

/// Un fijo que salió justo después de otro.
class Sucesor {
  const Sucesor({required this.fijo, required this.veces});

  final int fijo;
  final int veces;

  String get etiqueta => fijo.toString().padLeft(2, '0');
}

/// Los fijos que más veces salieron inmediatamente después de `fijo`.
///
/// Es la cuenta que hace el bolitero cuando dice «después del 5 monja siempre
/// tiran el 18 iglesia»: una transición medida sobre la serie, no una promesa.
List<Sucesor> sucesoresDe(
  List<Sorteo> serie,
  int fijo, {
  int maximo = 10,
}) {
  final conteo = <int, int>{};
  var total = 0;
  for (var i = 0; i < serie.length - 1; i++) {
    if (serie[i].fijos.isEmpty) continue;
    final actual = int.tryParse(serie[i].fijos.first);
    if (actual != fijo) continue;
    if (serie[i + 1].fijos.isEmpty) continue;
    final siguiente = int.tryParse(serie[i + 1].fijos.first);
    if (siguiente == null) continue;
    conteo[siguiente] = (conteo[siguiente] ?? 0) + 1;
    total++;
  }
  if (total == 0) return const <Sucesor>[];

  final orden = conteo.entries.toList()
    ..sort((a, b) {
      final porVeces = b.value.compareTo(a.value);
      return porVeces != 0 ? porVeces : a.key.compareTo(b.key);
    });
  return <Sucesor>[
    for (final entrada in orden.take(maximo))
      Sucesor(fijo: entrada.key, veces: entrada.value),
  ];
}

/// Cuántas veces salió cada fijo después de `fijo`, sobre el total de veces que
/// `fijo` salió. Sirve para poner el «de cada N veces» en la pantalla.
class TransicionFijo {
  const TransicionFijo({
    required this.fijo,
    required this.total,
    required this.sucesores,
  });

  final int fijo;
  final int total;
  final List<Sucesor> sucesores;

  bool get vacia => total == 0 || sucesores.isEmpty;

  /// «5 de 40 veces», en porcentaje entero.
  String porcentajeDe(Sucesor sucesor) {
    if (total == 0) return '—';
    return '${(sucesor.veces / total * 100).round()} %';
  }
}

/// La transición completa del último fijo de la serie.
TransicionFijo transicionDe(List<Sorteo> serie, int fijo, {int maximo = 10}) {
  var total = 0;
  for (var i = 0; i < serie.length - 1; i++) {
    if (serie[i].fijos.isEmpty) continue;
    if (int.tryParse(serie[i].fijos.first) != fijo) continue;
    total++;
  }
  return TransicionFijo(
    fijo: fijo,
    total: total,
    sucesores: sucesoresDe(serie, fijo, maximo: maximo),
  );
}
