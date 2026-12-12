/// Búsqueda de un patrón dibujado a mano en la tabla.
///
/// Un patrón no es una foto de la pantalla: es la **distancia** entre las
/// casillas elegidas. Si dibujás un fijo en M y otro dos días después en E, el
/// patrón es «M en el día 0, E en el día +2», y eso se busca en cualquier
/// semana de cualquier año: no importa que el original haya caído lunes.
///
/// Además de las casillas del dibujo se puede marcar un **objetivo**: una
/// casilla, vacía o no, cuya suerte se quiere ver en cada aparición. El
/// objetivo no participa de la comparación, solo se lee.
library;

import '../core/constants.dart';
import '../models/sorteo.dart';

/// Una casilla elegida por la persona, tal como está en el historial.
class CeldaOrigen {
  const CeldaOrigen({
    required this.orden,
    required this.turno,
    required this.fijo,
  });

  /// `aaaammdd`.
  final int orden;
  final String turno;
  final String fijo;
}

/// Una casilla del patrón, ya referida al ancla.
class CeldaPatron {
  const CeldaPatron({
    required this.dias,
    required this.turno,
    required this.fijo,
  });

  /// Días de calendario desde el ancla (el ancla es 0).
  final int dias;
  final String turno;
  final String fijo;
}

/// Qué se le exige a cada casilla al comparar.
///
/// Los filtros se pueden combinar; la pantalla se encarga de no ofrecer los que
/// se pisan entre sí (decena con terminal, global sin turno, etc.).
class FiltrosPatron {
  const FiltrosPatron({
    this.rotativo = false,
    this.decena = false,
    this.terminal = false,
    this.parejas = false,
    this.sinTurno = false,
    this.global = false,
    this.semana = false,
    this.diaMes = false,
  });

  /// Los mismos fijos, sin importar en qué casilla del dibujo caen.
  final bool rotativo;

  /// Compara solo la decena del fijo.
  final bool decena;

  /// Compara solo la terminal del fijo.
  final bool terminal;

  /// Si el fijo dibujado es una pareja, cualquier pareja vale.
  final bool parejas;

  /// Busca el dibujo también en los otros turnos de la misma lotería.
  final bool sinTurno;

  /// Busca en las tres loterías y en todos los turnos.
  final bool global;

  /// Exige el mismo día de la semana que el dibujo original.
  final bool semana;

  /// Exige el mismo día del mes que el dibujo original.
  final bool diaMes;

  static const FiltrosPatron nada = FiltrosPatron();

  bool get activo =>
      rotativo || decena || terminal || parejas || sinTurno || global ||
      semana || diaMes;

  int get cantidad => <bool>[
        rotativo,
        decena,
        terminal,
        parejas,
        sinTurno || global,
        semana,
        diaMes,
      ].where((v) => v).length;

  List<String> get etiquetas => <String>[
        if (rotativo) 'Rotativo',
        if (decena) 'Decena',
        if (terminal) 'Terminal',
        if (parejas) 'Parejas',
        if (sinTurno && !global) 'Sin turno',
        if (global) 'Global',
        if (semana) 'Misma semana',
        if (diaMes) 'Mismo día del mes',
      ];

  /// Cómo compara un fijo con la referencia del dibujo, en una línea.
  String get resumen {
    if (!activo) return 'Los mismos fijos en las mismas posiciones.';
    final partes = <String>[];
    if (global) {
      partes.add('busca en las tres loterías y todos los turnos');
    } else if (sinTurno) {
      partes.add('busca en todos los turnos de la lotería');
    }
    if (parejas) partes.add('una pareja vale por cualquier pareja');
    if (decena) partes.add('compara solo la decena');
    if (terminal) partes.add('compara solo la terminal');
    if (rotativo) partes.add('los fijos pueden caer en otra casilla');
    if (semana) partes.add('el ancla cae el mismo día de la semana');
    if (diaMes) partes.add('el ancla cae el mismo día del mes');
    final texto = partes.join('; ');
    return '${texto[0].toUpperCase()}${texto.substring(1)}.';
  }
}

/// Una aparición del patrón en el historial.
class CoincidenciaPatron {
  const CoincidenciaPatron({
    required this.estado,
    required this.turno,
    required this.ordenAncla,
    required this.ordenHasta,
    required this.turnos,
    required this.claves,
    this.ordenObjetivo,
    this.objetivoTurno,
    this.objetivoFijo,
  });

  /// La serie donde apareció (importa con los filtros sin turno y global).
  final String estado;
  final String turno;

  final int ordenAncla;
  final int ordenHasta;

  /// Turnos que hay que dibujar en la rejilla de esta aparición.
  final List<String> turnos;

  /// Posiciones del patrón: `aaaammdd|turno`.
  final Set<String> claves;

  final int? ordenObjetivo;
  final String? objetivoTurno;

  /// Lo que salió en la casilla objetivo. Nulo cuando quedó vacía.
  final String? objetivoFijo;

  String get rango {
    if (ordenHasta == ordenAncla) return formatearOrden(ordenAncla);
    return '${formatearOrden(ordenAncla)} → ${formatearOrden(ordenHasta)}';
  }

  String get serie => '$estado · $turno';
}

/// El patrón listo para buscar.
class PatronTabla {
  const PatronTabla({
    required this.estado,
    required this.origen,
    required this.celdas,
    this.objetivo,
  });

  final String estado;

  /// Las casillas como se dibujaron, con sus fechas reales.
  final List<CeldaOrigen> origen;

  /// Las mismas casillas, con la distancia en días respecto del ancla.
  final List<CeldaPatron> celdas;

  /// Casilla marcada como objetivo (no participa de la comparación).
  final CeldaOrigen? objetivo;

  int get cantidad => celdas.length;

  /// Días del dibujo, contando el objetivo: la ventana de resultados tiene que
  /// llegar hasta él aunque caiga fuera de las casillas del patrón.
  int get diasMin {
    final dias = <int>[
      for (final c in celdas) c.dias,
      if (objetivoDias != null) objetivoDias!,
    ];
    return dias.reduce((a, b) => a < b ? a : b);
  }

  int get diasMax {
    final dias = <int>[
      for (final c in celdas) c.dias,
      if (objetivoDias != null) objetivoDias!,
    ];
    return dias.reduce((a, b) => a > b ? a : b);
  }

  /// Días desde el ancla hasta el objetivo.
  int? get objetivoDias {
    final c = objetivo;
    if (c == null) return null;
    return diasEntre(
      fechaDeOrden(origen.first.orden),
      fechaDeOrden(c.orden),
    );
  }

  /// Los turnos que usa el patrón, en el orden del día.
  List<String> get turnos {
    final usados = <String>{for (final c in celdas) c.turno};
    final orden = kTurnosPorState[estado] ?? const <String>['M'];
    return <String>[
      for (final turno in orden)
        if (usados.contains(turno)) turno,
      for (final turno in usados)
        if (!orden.contains(turno)) turno,
    ];
  }

  /// Firma estable del patrón, sus filtros no incluidos.
  String get huella =>
      '$estado|${objetivo == null ? '-' : '${objetivo!.orden}${objetivo!.turno}'}|'
      '${celdas.map((c) => '${c.dias}${c.turno}${c.fijo}').join(',')}';

  /// Arma el patrón a partir de las casillas elegidas. Devuelve `null` si hay
  /// menos de dos casillas distintas: con una sola no hay dibujo que buscar.
  static PatronTabla? construir({
    required String estado,
    required List<CeldaOrigen> elegidas,
    CeldaOrigen? objetivo,
  }) {
    final unicas = <String, CeldaOrigen>{};
    for (final celda in elegidas) {
      unicas['${celda.orden}-${celda.turno}'] = celda;
    }
    final lista = unicas.values.toList()
      ..sort((a, b) {
        final porDia = a.orden.compareTo(b.orden);
        if (porDia != 0) return porDia;
        return ordenDeTurno(estado, a.turno)
            .compareTo(ordenDeTurno(estado, b.turno));
      });
    if (lista.length < 2) return null;

    final ancla = lista.first;
    final base = fechaDeOrden(ancla.orden);
    return PatronTabla(
      estado: estado,
      origen: lista,
      celdas: <CeldaPatron>[
        for (final celda in lista)
          CeldaPatron(
            dias: diasEntre(base, fechaDeOrden(celda.orden)),
            turno: celda.turno,
            fijo: celda.fijo,
          ),
      ],
      objetivo: objetivo,
    );
  }
}

/// Posición del turno dentro del día (M antes que E, E antes que N).
int ordenDeTurno(String estado, String turno) {
  final lista = kTurnosPorState[estado] ?? const <String>['M'];
  final indice = lista.indexOf(turno);
  return indice < 0 ? lista.length : indice;
}

/// `aaaammdd` → fecha.
DateTime fechaDeOrden(int orden) =>
    DateTime(orden ~/ 10000, (orden ~/ 100) % 100, orden % 100);

/// Fecha → `aaaammdd`.
int ordenDeFecha(DateTime fecha) =>
    fecha.year * 10000 + fecha.month * 100 + fecha.day;

/// Días de calendario entre dos fechas. Se hace en UTC para que un cambio de
/// horario no devuelva 1 día cuando pasaron 23 horas.
int diasEntre(DateTime desde, DateTime hasta) => DateTime.utc(
      hasta.year,
      hasta.month,
      hasta.day,
    ).difference(DateTime.utc(desde.year, desde.month, desde.day)).inDays;

DateTime sumarDias(DateTime base, int dias) =>
    DateTime(base.year, base.month, base.day + dias);

/// Texto corto `dd/mm/aa`.
String formatearOrden(int orden) {
  final fecha = fechaDeOrden(orden);
  return '${fecha.day.toString().padLeft(2, '0')}/'
      '${fecha.month.toString().padLeft(2, '0')}/'
      '${(fecha.year % 100).toString().padLeft(2, '0')}';
}

/// Todos los sorteos indexados: estado → `aaaammdd` → turno → fijo.
///
/// Se construye una vez y se reusa: recorrer los 66 000 sorteos en cada
/// búsqueda se nota en un teléfono.
Map<String, Map<int, Map<String, String>>> indicesDe(List<Sorteo> datos) {
  final salida = <String, Map<int, Map<String, String>>>{};
  for (final sorteo in datos) {
    if (!sorteo.fechaValida || sorteo.fijos.isEmpty) continue;
    final estado = salida[sorteo.state] ??= <int, Map<String, String>>{};
    (estado[sorteo.orden] ??= <String, String>{})[sorteo.draw] =
        sorteo.fijos.first;
  }
  return salida;
}

/// Índice de una sola lotería: `aaaammdd` → turno → fijo.
Map<int, Map<String, String>> indiceDeSerie(List<Sorteo> datos, String estado) =>
    indicesDe(datos)[estado] ?? <int, Map<String, String>>{};

class _Serie {
  const _Serie(this.estado, this.turno);

  final String estado;

  /// Cuando no es nulo, todas las casillas se comparan en este turno.
  final String? turno;
}

List<_Serie> _seriesDe(PatronTabla patron, FiltrosPatron filtros) {
  if (filtros.global) {
    return <_Serie>[
      for (final estado in kEstados)
        for (final turno in kTurnosPorState[estado] ?? const <String>['M'])
          _Serie(estado, turno),
    ];
  }
  if (filtros.sinTurno) {
    return <_Serie>[
      for (final turno
          in kTurnosPorState[patron.estado] ?? const <String>['M'])
        _Serie(patron.estado, turno),
    ];
  }
  return <_Serie>[_Serie(patron.estado, null)];
}

bool _esPareja(String fijo) => fijo.length == 2 && fijo[0] == fijo[1];

/// La referencia de una casilla según los filtros: fijo completo, decena o
/// terminal.
String _referencia(String fijo, FiltrosPatron filtros) {
  if (fijo.length < 2) return fijo;
  if (filtros.decena) return fijo[0];
  if (filtros.terminal) return fijo[1];
  return fijo;
}

/// Compara los valores encontrados con lo dibujado.
///
/// Con `rotativo` los fijos pueden caer en otra casilla: se comparan las dos
/// listas como conjuntos con repetición. Las parejas marcadas como comodín se
/// descuentan aparte.
bool _cumple(
  List<String> valores,
  List<CeldaPatron> celdas,
  FiltrosPatron filtros,
) {
  final comodines = <int>[];
  final referencias = <String>[];
  for (var i = 0; i < celdas.length; i++) {
    final fijo = celdas[i].fijo;
    if (filtros.parejas && _esPareja(fijo)) {
      comodines.add(i);
    } else {
      referencias.add(_referencia(fijo, filtros));
    }
  }
  final sueltos = <String>[...valores];

  if (filtros.rotativo) {
    for (final referencia in referencias) {
      final indice =
          sueltos.indexWhere((v) => _referencia(v, filtros) == referencia);
      if (indice < 0) return false;
      sueltos.removeAt(indice);
    }
    for (var comodin = 0; comodin < comodines.length; comodin++) {
      final indice = sueltos.indexWhere(_esPareja);
      if (indice < 0) return false;
      sueltos.removeAt(indice);
    }
    return true;
  }

  // Sin rotativo cada referencia pertenece a su casilla.
  for (var i = 0; i < celdas.length; i++) {
    final valor = valores[i];
    final fijo = celdas[i].fijo;
    if (filtros.parejas && _esPareja(fijo)) {
      if (!_esPareja(valor)) return false;
    } else if (_referencia(valor, filtros) != _referencia(fijo, filtros)) {
      return false;
    }
  }
  return true;
}

/// Busca el patrón en el historial, de lo más nuevo a lo más viejo.
///
/// Compara por fijo (o por decena, terminal, pareja o conjunto, según los
/// filtros) y por distancia: no exige que las casillas caigan en el mismo día
/// de la semana ni en el mismo mes que el dibujo original.
List<CoincidenciaPatron> buscarPatron({
  required Map<String, Map<int, Map<String, String>>> indices,
  required PatronTabla patron,
  FiltrosPatron filtros = FiltrosPatron.nada,
  int limite = 500,
}) {
  final salida = <CoincidenciaPatron>[];
  for (final serie in _seriesDe(patron, filtros)) {
    final indice = indices[serie.estado];
    if (indice == null || indice.isEmpty) continue;
    salida.addAll(
      _buscarEnSerie(
        indice: indice,
        patron: patron,
        filtros: filtros,
        serie: serie,
        limite: limite - salida.length,
      ),
    );
    if (salida.length >= limite) break;
  }

  salida.sort((a, b) {
    final porFecha = b.ordenAncla.compareTo(a.ordenAncla);
    if (porFecha != 0) return porFecha;
    final porEstado = a.estado.compareTo(b.estado);
    if (porEstado != 0) return porEstado;
    return ordenDeTurno(a.estado, a.turno)
        .compareTo(ordenDeTurno(b.estado, b.turno));
  });
  return salida.length > limite ? salida.sublist(0, limite) : salida;
}

List<CoincidenciaPatron> _buscarEnSerie({
  required Map<int, Map<String, String>> indice,
  required PatronTabla patron,
  required FiltrosPatron filtros,
  required _Serie serie,
  required int limite,
}) {
  if (limite <= 0) return <CoincidenciaPatron>[];

  final ancla = patron.celdas.first;
  final turnoAncla = serie.turno ?? ancla.turno;

  final celdas = <(int, String, String)>[
    for (final celda in patron.celdas)
      (celda.dias, serie.turno ?? celda.turno, celda.fijo),
  ];
  final objetivo = patron.objetivo;
  final objetivoDias = patron.objetivoDias;
  final objetivoTurno = objetivo == null
      ? null
      : (serie.turno ?? objetivo.turno);

  final original = fechaDeOrden(patron.origen.first.orden);
  final diaSemana = original.weekday;
  final diaMes = original.day;

  // De mayor a menor: el recorrido ya sale de lo más nuevo a lo más viejo.
  final candidatos = <int>[
    for (final orden in indice.keys)
      if (indice[orden]!.containsKey(turnoAncla)) orden,
  ]..sort((a, b) => b.compareTo(a));

  final turnos = <String>[
    for (final turno in patron.turnos) serie.turno ?? turno,
    if (objetivoTurno != null &&
        !patron.turnos.contains(objetivoTurno) &&
        !(serie.turno != null && patron.turnos.contains(serie.turno)))
      objetivoTurno,
  ]..sort((a, b) => ordenDeTurno(serie.estado, a)
      .compareTo(ordenDeTurno(serie.estado, b)));

  final salida = <CoincidenciaPatron>[];
  for (final orden in candidatos) {
    if (salida.length >= limite) break;
    final base = fechaDeOrden(orden);
    if (filtros.semana && base.weekday != diaSemana) continue;
    if (filtros.diaMes && base.day != diaMes) continue;

    final valores = <String>[];
    var faltante = false;
    for (final (dias, turno, _) in celdas) {
      final valor = indice[ordenDeFecha(sumarDias(base, dias))]?[turno];
      if (valor == null) {
        faltante = true;
        break;
      }
      valores.add(valor);
    }
    if (faltante) continue;
    if (!_cumple(valores, patron.celdas, filtros)) continue;

    final claves = <String>{};
    for (final (dias, turno, _) in celdas) {
      claves.add('${ordenDeFecha(sumarDias(base, dias))}|$turno');
    }

    int? ordenObjetivo;
    String? fijoObjetivo;
    if (objetivoDias != null) {
      ordenObjetivo = ordenDeFecha(sumarDias(base, objetivoDias));
      fijoObjetivo = indice[ordenObjetivo]?[objetivoTurno];
    }

    final ultima = celdas.reduce(
      (a, b) => (a.$1 > b.$1 ||
              (a.$1 == b.$1 &&
                  ordenDeTurno(serie.estado, a.$2) >
                      ordenDeTurno(serie.estado, b.$2)))
          ? a
          : b,
    );

    salida.add(
      CoincidenciaPatron(
        estado: serie.estado,
        turno: serie.turno ?? turnoAncla,
        ordenAncla: orden,
        ordenHasta: ordenDeFecha(sumarDias(base, ultima.$1)),
        turnos: turnos,
        claves: claves,
        ordenObjetivo: ordenObjetivo,
        objetivoTurno: objetivoTurno,
        objetivoFijo: fijoObjetivo,
      ),
    );
  }

  return salida;
}

/// Domingo de la semana del primer día del dibujo, una semana antes: la ventana
/// que se muestra arriba y abajo del patrón.
(DateTime, int) ventanaDePatron(PatronTabla patron) {
  final primero =
      sumarDias(fechaDeOrden(patron.origen.first.orden), patron.diasMin);
  final ultimo =
      sumarDias(fechaDeOrden(patron.origen.first.orden), patron.diasMax);
  return _ventana(primero, ultimo);
}

/// La ventana de una aparición: una semana por encima y una por debajo.
(DateTime, int) ventanaDeCoincidencia(
  PatronTabla patron,
  CoincidenciaPatron coincidencia,
) {
  final base = fechaDeOrden(coincidencia.ordenAncla);
  return _ventana(
    sumarDias(base, patron.diasMin),
    sumarDias(base, patron.diasMax),
  );
}

(DateTime, int) _ventana(DateTime primero, DateTime ultimo) {
  final domingo = DateTime(
    primero.year,
    primero.month,
    primero.day - (primero.weekday % 7),
  );
  final inicio = sumarDias(domingo, -7);
  final fin = sumarDias(ultimo, 7);
  final semanas = (diasEntre(inicio, fin) ~/ 7) + 1;
  return (inicio, semanas);
}
