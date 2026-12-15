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
    this.mes = 1,
    this.dia = 1,
  });

  /// Días de calendario desde el ancla (el ancla es 0).
  final int dias;
  final String turno;
  final String fijo;

  /// Mes y día del calendario donde se dibujó la casilla.
  ///
  /// En la vista por turnos la distancia en días ya dice todo; en Cubabingo la
  /// fila es el día del mes y la columna es el mes, así que la posición del
  /// dibujo es esta, no la distancia.
  final int mes;
  final int dia;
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
    this.mantenerAspecto = false,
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

  /// Exige que el dibujo encontrado conserve su forma visual en la rejilla.
  ///
  /// La rejilla es la ventana: cada fila es una semana de siete días y las
  /// casillas no se salen de ahí. Una figura dibujada con el ancla en lunes
  /// solo se ve igual cuando el ancla cae en un día que deja la figura entera
  /// dentro de las siete columnas; si una casilla cruza el borde de la semana
  /// salta de fila y la figura se deforma. Esas apariciones no cuentan.
  ///
  /// Con «sin turno» y «global» la figura entera se corre de columna, nunca se
  /// aplasta en una sola: una L dibujada en M y E sigue siendo una L.
  final bool mantenerAspecto;

  static const FiltrosPatron nada = FiltrosPatron();

  /// Copia con los campos que se cambian. `null` deja el valor como estaba.
  FiltrosPatron copyWith({
    bool? rotativo,
    bool? decena,
    bool? terminal,
    bool? parejas,
    bool? sinTurno,
    bool? global,
    bool? semana,
    bool? diaMes,
    bool? mantenerAspecto,
  }) =>
      FiltrosPatron(
        rotativo: rotativo ?? this.rotativo,
        decena: decena ?? this.decena,
        terminal: terminal ?? this.terminal,
        parejas: parejas ?? this.parejas,
        sinTurno: sinTurno ?? this.sinTurno,
        global: global ?? this.global,
        semana: semana ?? this.semana,
        diaMes: diaMes ?? this.diaMes,
        mantenerAspecto: mantenerAspecto ?? this.mantenerAspecto,
      );

  bool get activo =>
      rotativo || decena || terminal || parejas || sinTurno || global ||
      semana || diaMes || mantenerAspecto;

  int get cantidad => <bool>[
        rotativo,
        decena,
        terminal,
        parejas,
        sinTurno || global,
        semana,
        diaMes,
        mantenerAspecto,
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
        if (mantenerAspecto) 'Mantener aspecto',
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
    if (mantenerAspecto) {
      partes.add('la figura se mantiene entera dentro de la rejilla, sin cruzar '
          'el borde de la semana');
    }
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
            mes: (celda.orden ~/ 100) % 100,
            dia: celda.orden % 100,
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
  const _Serie(this.estado, this.turno, {this.corrimiento = 0});

  final String estado;

  /// Cuando no es nulo, todas las casillas se comparan en este turno.
  final String? turno;

  /// Columnas que se corre la figura entera, para conservar su forma.
  final int corrimiento;
}

/// Cuántas columnas de turno tiene la lotería más ancha (hoy, tres).
int _anchoDeTurnos() {
  var ancho = 1;
  for (final turnos in kTurnosPorState.values) {
    if (turnos.length > ancho) ancho = turnos.length;
  }
  return ancho;
}

List<_Serie> _seriesDe(PatronTabla patron, FiltrosPatron filtros) {
  // En búsqueda global/sin turno se traslada la figura completa entre
  // columnas de turno. Nunca se aplastan sus casillas en una sola columna:
  // si el dibujo ocupa M y E, la coincidencia también debe ocupar ambas.
  final desplazaTurnos = filtros.global || filtros.sinTurno;
  final corrimientos = desplazaTurnos
      ? <int>[for (var d = 1 - _anchoDeTurnos(); d < _anchoDeTurnos(); d++) d]
      : const <int>[0];

  if (filtros.global) {
    return <_Serie>[
      for (final estado in kEstados)
        for (final corrimiento in corrimientos)
          _Serie(estado, null, corrimiento: corrimiento),
    ];
  }
  if (filtros.sinTurno) {
    return <_Serie>[
      for (final corrimiento in corrimientos)
        _Serie(patron.estado, null, corrimiento: corrimiento),
    ];
  }
  return <_Serie>[_Serie(patron.estado, null)];
}

bool _esPareja(String fijo) => fijo.length == 2 && fijo[0] == fijo[1];

/// Turno de destino al correr la figura `delta` columnas.
///
/// Devuelve `null` cuando la columna se sale de la lotería: en Georgia hay tres
/// turnos y en Florida dos, así que una figura de tres columnas no entra en una
/// rejilla de dos.
String? turnoDesplazado(List<String> turnos, String turno, int delta) {
  final desde = turnos.indexOf(turno);
  if (desde < 0) return null;
  final hasta = desde + delta;
  if (hasta < 0 || hasta >= turnos.length) return null;
  return turnos[hasta];
}

/// El primer día en que cada turno tuvo sorteo.
///
/// No todas las loterías arrancaron con todos los turnos: Florida empezó con
/// Tarde y el Día vino después. Sin esta marca, una figura podía «aparecer» en
/// un año donde su casilla objetivo todavía no existía, y el conteo salía con
/// vacíos que nunca fueron una salida posible.
Map<String, int> _primeraAparicion(
  String estado,
  Map<int, Map<String, String>> indice,
) {
  final salida = <String, int>{};
  for (final orden in indice.keys) {
    for (final turno in indice[orden]!.keys) {
      final previo = salida[turno];
      if (previo == null || orden < previo) salida[turno] = orden;
    }
  }
  return salida;
}

/// Columna de la rejilla Cubabingo: cada mes ocupa tantas columnas como turnos
/// tenga la lotería.
int columnaCubabingo(int mes, String turno, List<String> turnos) {
  final indice = turnos.indexOf(turno);
  return (mes - 1) * turnos.length + (indice < 0 ? 0 : indice);
}

/// Vuelve de una columna de la rejilla a su año, su mes y su turno.
///
/// La columna puede salirse del año (la figura cruza de diciembre a enero), así
/// que el año viene como corrimiento.
(int, int, String) mesDeColumnaCubabingo(int columna, List<String> turnos) {
  final ancho = turnos.length;
  // La división de Dart trunca hacia cero y acá hace falta el piso: la columna
  // -1 es diciembre del año anterior, no enero de este.
  final bloque = 12 * ancho;
  final anio = (columna - columna % bloque) ~/ bloque;
  final resto = columna % bloque;
  return (anio, resto ~/ ancho + 1, turnos[resto % ancho]);
}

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
  bool cubabingo = false,
}) {
  // Mantener el aspecto es mantener la posición de cada repetición: con
  // rotativo las casillas cambian de lugar y el aspecto ya no significa nada.
  final efectivos =
      filtros.mantenerAspecto ? filtros.copyWith(rotativo: false) : filtros;

  final salida = <CoincidenciaPatron>[];
  if (cubabingo) {
    // En Cubabingo la rejilla es otra: las filas son días del mes y las
    // columnas meses con sus turnos. La forma del dibujo se busca tal cual en
    // esa rejilla, así que «mantener aspecto» no es una opción: es la regla.
    for (final estado in filtros.global ? kEstados : <String>[patron.estado]) {
      final indice = indices[estado];
      if (indice == null || indice.isEmpty) continue;
      salida.addAll(
        _buscarEnCubabingo(
          indice: indice,
          patron: patron,
          filtros: efectivos.copyWith(mantenerAspecto: false),
          estado: estado,
          limite: limite - salida.length,
          primeraAparicion: _primeraAparicion(estado, indice),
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

  for (final serie in _seriesDe(patron, efectivos)) {
    final indice = indices[serie.estado];
    if (indice == null || indice.isEmpty) continue;
    salida.addAll(
      _buscarEnSerie(
        indice: indice,
        patron: patron,
        filtros: efectivos,
        serie: serie,
        limite: limite - salida.length,
        primeraAparicion: _primeraAparicion(serie.estado, indice),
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
  Map<String, int> primeraAparicion = const <String, int>{},
}) {
  if (limite <= 0) return <CoincidenciaPatron>[];

  final turnosDeLaLoteria =
      kTurnosPorState[serie.estado] ?? const <String>['M'];

  // Con «mantener aspecto» cada casilla guarda su columna y la figura se corre
  // entera; si alguna columna se sale de la lotería, la figura no cabe y no se
  // busca. Nunca se aplastan todas las casillas en un solo turno: eso rompía
  // cualquier dibujo que ocupara más de una columna.
  final celdas = <(int, String, String)>[];
  for (final celda in patron.celdas) {
    final turno = serie.turno ??
        turnoDesplazado(turnosDeLaLoteria, celda.turno, serie.corrimiento);
    if (turno == null) return <CoincidenciaPatron>[];
    celdas.add((celda.dias, turno, celda.fijo));
  }
  final turnoAncla = celdas.first.$2;
  final objetivo = patron.objetivo;
  final objetivoDias = patron.objetivoDias;
  final objetivoTurno = objetivo == null
      ? null
      : (serie.turno ??
          turnoDesplazado(turnosDeLaLoteria, objetivo.turno, serie.corrimiento));
  if (objetivo != null && objetivoTurno == null) {
    return <CoincidenciaPatron>[];
  }

  final original = fechaDeOrden(patron.origen.first.orden);
  final diaSemana = original.weekday;
  final diaMes = original.day;

  // «Mantener aspecto»: la rejilla es la ventana y la figura no puede cruzar
  // su borde. Cada fila es una semana de siete días; una casilla que en el
  // dibujo queda a un lado del ancla y en la aparición cae al otro lado del
  // borde salta de fila y la figura se deforma. Por eso solo valen las
  // apariciones cuyo día de la semana deja el dibujo entero dentro de las
  // siete columnas, con la misma forma que se dibujó.
  final columnaAncla = diaSemana % 7;
  var columnaMin = columnaAncla;
  var columnaMax = columnaAncla;
  if (filtros.mantenerAspecto) {
    columnaMin = 7;
    columnaMax = -1;
    for (final (dias, _, _) in celdas) {
      final indice = columnaAncla + dias;
      // Piso de la división: la semana anterior a la del ancla es la -1.
      final columna = indice - ((indice - indice % 7) ~/ 7) * 7;
      if (columna < columnaMin) columnaMin = columna;
      if (columna > columnaMax) columnaMax = columna;
    }
  }

  // De mayor a menor: el recorrido ya sale de lo más nuevo a lo más viejo.
  final candidatos = <int>[
    for (final orden in indice.keys)
      if (indice[orden]!.containsKey(turnoAncla)) orden,
  ]..sort((a, b) => b.compareTo(a));

  // Los turnos que hay que dibujar: los del dibujo (todos apuntando al de la
  // serie cuando la búsqueda es sin turno) más el del objetivo. Se guardan en
  // un conjunto: con «sin turno» o «global» todos caen en el mismo, y antes se
  // agregaba dos veces y la rejilla salía duplicada.
  final turnos = <String>{
    for (final (_, turno, _) in celdas) turno,
    if (objetivoTurno != null) objetivoTurno,
  }.toList()
    ..sort((a, b) => ordenDeTurno(serie.estado, a)
        .compareTo(ordenDeTurno(serie.estado, b)));

  final salida = <CoincidenciaPatron>[];
  for (final orden in candidatos) {
    if (salida.length >= limite) break;
    final base = fechaDeOrden(orden);
    if (filtros.semana && base.weekday != diaSemana) continue;
    if (filtros.diaMes && base.day != diaMes) continue;
    if (filtros.mantenerAspecto) {
      // Cuánto se corre el ancla de columna respecto del dibujo original: la
      // figura se traslada entera y tiene que seguir dentro de la semana.
      final corrimiento = base.weekday % 7 - columnaAncla;
      if (columnaMin + corrimiento < 0) continue;
      if (columnaMax + corrimiento > 6) continue;
    }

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
      // Si la lotería todavía no jugaba ese turno, la casilla objetivo no
      // existía: la aparición no cuenta. Un turno que ya jugaba y ese día no
      // sorteó sí cuenta, y va como vacío.
      final inicio = primeraAparicion[objetivoTurno];
      if (inicio != null && ordenObjetivo < inicio) continue;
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

/// Busca la figura en la rejilla de Cubabingo: filas de días del mes y
/// columnas de mes con turno.
///
/// La forma se toma de la tabla, no del calendario: una casilla a tres filas
/// abajo y dos columnas a la derecha del ancla cae siempre ahí, aunque entre las
/// dos fechas haya veinte días o dos. Es la forma que el usuario ve dibujada.
List<CoincidenciaPatron> _buscarEnCubabingo({
  required Map<int, Map<String, String>> indice,
  required PatronTabla patron,
  required FiltrosPatron filtros,
  required String estado,
  required int limite,
  required Map<String, int> primeraAparicion,
}) {
  if (limite <= 0) return <CoincidenciaPatron>[];

  final turnos = kTurnosPorState[estado] ?? const <String>['M'];
  final ancla = patron.celdas.first;
  final colAncla = columnaCubabingo(ancla.mes, ancla.turno, turnos);

  final celdas = <(int, int, String)>[
    for (final celda in patron.celdas)
      (
        celda.dia - ancla.dia,
        columnaCubabingo(celda.mes, celda.turno, turnos) - colAncla,
        celda.fijo,
      ),
  ];

  final objetivo = patron.objetivo;
  final objetivoForma = objetivo == null
      ? null
      : (
          (objetivo.orden % 100) - ancla.dia,
          columnaCubabingo((objetivo.orden ~/ 100) % 100, objetivo.turno, turnos) -
              colAncla,
        );

  final original = fechaDeOrden(patron.origen.first.orden);
  final diaSemana = original.weekday;
  final diaMes = original.day;

  final candidatos = <(int, String)>[
    for (final orden in indice.keys)
      for (final turno in indice[orden]!.keys) (orden, turno),
  ]..sort((a, b) {
      final porFecha = b.$1.compareTo(a.$1);
      if (porFecha != 0) return porFecha;
      return ordenDeTurno(estado, a.$2).compareTo(ordenDeTurno(estado, b.$2));
    });

  final salida = <CoincidenciaPatron>[];
  for (final (orden, turnoAncla) in candidatos) {
    if (salida.length >= limite) break;
    final base = fechaDeOrden(orden);
    if (filtros.semana && base.weekday != diaSemana) continue;
    if (filtros.diaMes && base.day != diaMes) continue;
    // El ancla también tiene que existir para ese turno.
    final inicioAncla = primeraAparicion[turnoAncla];
    if (inicioAncla != null && orden < inicioAncla) continue;

    final colBase = columnaCubabingo(base.month, turnoAncla, turnos);

    final valores = <String>[];
    final claves = <String>{};
    final usados = <String>{};
    var faltante = false;
    var ordenHasta = orden;
    for (final (dd, dc, _) in celdas) {
      final (salto, mes, turno) = mesDeColumnaCubabingo(colBase + dc, turnos);
      final dia = base.day + dd;
      if (dia < 1 || dia > 31) {
        faltante = true;
        break;
      }
      final fecha = DateTime(base.year + salto, mes, dia);
      // El día 30 de febrero no existe: la figura no cabe en ese mes.
      if (fecha.month != mes || fecha.day != dia) {
        faltante = true;
        break;
      }
      final claveOrden = ordenDeFecha(fecha);
      final valor = indice[claveOrden]?[turno];
      if (valor == null) {
        faltante = true;
        break;
      }
      valores.add(valor);
      claves.add('$claveOrden|$turno');
      if (claveOrden > ordenHasta) ordenHasta = claveOrden;
    }
    if (faltante) continue;
    if (!_cumple(valores, patron.celdas, filtros)) continue;

    int? ordenObjetivo;
    String? objetivoTurno;
    String? fijoObjetivo;
    if (objetivoForma != null) {
      final (dd, dc) = objetivoForma;
      final (salto, mes, turno) = mesDeColumnaCubabingo(colBase + dc, turnos);
      final dia = base.day + dd;
      if (dia < 1 || dia > 31) continue;
      final fecha = DateTime(base.year + salto, mes, dia);
      if (fecha.month != mes || fecha.day != dia) continue;
      ordenObjetivo = ordenDeFecha(fecha);
      objetivoTurno = turno;
      final inicio = primeraAparicion[turno];
      if (inicio != null && ordenObjetivo < inicio) continue;
      fijoObjetivo = indice[ordenObjetivo]?[turno];
    }

    salida.add(
      CoincidenciaPatron(
        estado: estado,
        turno: turnoAncla,
        ordenAncla: orden,
        ordenHasta: ordenHasta,
        turnos: usados.toList()
          ..sort((a, b) => ordenDeTurno(estado, a)
              .compareTo(ordenDeTurno(estado, b))),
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

/// Un fijo con las veces que se repitió entre las apariciones.
class ConteoPatron {
  const ConteoPatron({
    required this.fijo,
    required this.veces,
    required this.total,
  });

  /// El fijo repetido. Vacío cuando la casilla no tenía sorteo.
  final String fijo;

  /// Apariciones en las que apareció (una vez por aparición, no por casilla).
  final int veces;

  /// Apariciones leídas: el denominador de la parte.
  final int total;

  bool get vacio => fijo.isEmpty;

  String get etiqueta => vacio ? '—' : fijo;

  /// Del 0 al 1.
  double get parte => total == 0 ? 0 : veces / total;

  String get porcentaje => '${(parte * 100).toStringAsFixed(1)} %';
}

/// Lo que salió en la casilla objetivo, agrupado por repeticiones.
///
/// El objetivo es uno por aparición, así que `veces` cuenta apariciones y el
/// porcentaje se lee directo: «salió en 7 de las 23 apariciones».
List<ConteoPatron> objetivosDe(List<CoincidenciaPatron> coincidencias) {
  final conteo = <String, int>{};
  var total = 0;
  for (final coincidencia in coincidencias) {
    if (coincidencia.objetivoTurno == null) continue;
    total++;
    final fijo = (coincidencia.objetivoFijo ?? '').trim();
    conteo[fijo] = (conteo[fijo] ?? 0) + 1;
  }
  if (total == 0) return const <ConteoPatron>[];
  return <ConteoPatron>[
    for (final entrada in conteo.entries)
      ConteoPatron(fijo: entrada.key, veces: entrada.value, total: total),
  ]..sort((a, b) {
      // Las casillas que quedaron vacías no son un fijo: van al final.
      if (a.vacio != b.vacio) return a.vacio ? 1 : -1;
      final porVeces = b.veces.compareTo(a.veces);
      return porVeces != 0 ? porVeces : a.fijo.compareTo(b.fijo);
    });
}

/// El entorno de un dibujo: las casillas adyacentes a cada casilla suya.
///
/// La rejilla es la ventana, como en el busca minas: cada casilla tiene hasta
/// ocho vecinas (las de al lado y las de las esquinas) y las que caen fuera de
/// las siete columnas de la semana no existen. Si una casilla es vecina de dos
/// casillas del dibujo se toma una sola vez.
///
/// Se devuelve en días respecto del ancla y turno, igual que `celdas`, porque
/// es lo que se lee en cada aparición para contar el entorno.
List<(int, String)> anilloDePatron(PatronTabla patron) {
  if (patron.celdas.isEmpty) return const <(int, String)>[];
  final turnos = kTurnosPorState[patron.estado] ?? const <String>['M'];
  final ancla = fechaDeOrden(patron.origen.first.orden);
  final columnaAncla = ancla.weekday % 7; // domingo = 0

  final ocupadas = <String>{
    for (final celda in patron.celdas)
      if (turnos.contains(celda.turno)) '${celda.dias}|${celda.turno}',
  };
  final vistas = <String>{};
  final salida = <(int, String)>[];
  for (final celda in patron.celdas) {
    if (!turnos.contains(celda.turno)) continue;
    final indice = columnaAncla + celda.dias;
    final fila = (indice - indice % 7) ~/ 7;
    final columna = indice - fila * 7;
    for (var df = -1; df <= 1; df++) {
      for (var dc = -1; dc <= 1; dc++) {
        if (df == 0 && dc == 0) continue;
        final vecina = columna + dc;
        // El borde de la rejilla: la semana tiene siete columnas y nada más.
        if (vecina < 0 || vecina > 6) continue;
        final dias = (fila + df) * 7 + (vecina - columnaAncla);
        final clave = '$dias|${celda.turno}';
        if (ocupadas.contains(clave)) continue;
        if (!vistas.add(clave)) continue;
        salida.add((dias, celda.turno));
      }
    }
  }
  return salida;
}

/// El entorno de un dibujo: los fijos del anillo, agrupados por repeticiones.
class EntornoPatron {
  const EntornoPatron({
    required this.conteos,
    required this.apariciones,
    required this.casillas,
  });

  /// Los más repetidos, de mayor a menor.
  final List<ConteoPatron> conteos;

  /// Apariciones en las que el anillo tenía al menos un fijo.
  final int apariciones;

  /// Casillas que forman el anillo.
  final int casillas;

  bool get vacio => conteos.isEmpty;

  static const EntornoPatron nada =
      EntornoPatron(conteos: <ConteoPatron>[], apariciones: 0, casillas: 0);
}

/// Calcula las ocho vecinas de cada casilla usando las coordenadas reales
/// de la coincidencia. El anillo se adapta al turno y posición donde apareció.
Set<String> anilloDeCoincidencia(CoincidenciaPatron coincidencia) {
  final ocupadas = coincidencia.claves;
  final vistas = <String>{};
  for (final clave in ocupadas) {
    final partes = clave.split('|');
    if (partes.length != 2) continue;
    final orden = int.tryParse(partes[0]);
    if (orden == null) continue;
    final turno = partes[1];
    final fecha = fechaDeOrden(orden);
    final columna = fecha.weekday % 7;
    for (var df = -1; df <= 1; df++) {
      for (var dc = -1; dc <= 1; dc++) {
        if (df == 0 && dc == 0) continue;
        final vecina = columna + dc;
        if (vecina < 0 || vecina > 6) continue;
        final fechaVecina = sumarDias(fecha, df * 7 + dc);
        final claveVecina = '${ordenDeFecha(fechaVecina)}|$turno';
        if (!ocupadas.contains(claveVecina)) vistas.add(claveVecina);
      }
    }
  }
  return vistas;
}

/// Junta los fijos del anillo de todas las apariciones y los ordena por
/// repeticiones. Un fijo cuenta una vez por aparición aunque toque varias
/// casillas del anillo.
EntornoPatron entornoDe({
  required PatronTabla patron,
  required List<CoincidenciaPatron> coincidencias,
  required Map<String, Map<int, Map<String, String>>> indices,
  int top = 10,
}) {
  if (coincidencias.isEmpty) return EntornoPatron.nada;

  final conteo = <String, int>{};
  var apariciones = 0;
  var casillasMaximas = 0;
  for (final coincidencia in coincidencias) {
    final indice = indices[coincidencia.estado];
    if (indice == null) continue;
    final anillo = anilloDeCoincidencia(coincidencia);
    if (anillo.isEmpty) continue;
    if (anillo.length > casillasMaximas) casillasMaximas = anillo.length;
    final vistos = <String>{};
    for (final clave in anillo) {
      final partes = clave.split('|');
      final orden = int.tryParse(partes.first);
      if (orden == null || partes.length != 2) continue;
      final fijo = indice[orden]?[partes[1]];
      if (fijo == null || fijo.isEmpty) continue;
      vistos.add(fijo);
    }
    if (vistos.isEmpty) continue;
    apariciones++;
    for (final fijo in vistos) {
      conteo[fijo] = (conteo[fijo] ?? 0) + 1;
    }
  }
  if (apariciones == 0) {
    return EntornoPatron(
      conteos: const <ConteoPatron>[],
      apariciones: 0,
      casillas: casillasMaximas,
    );
  }

  final lista = <ConteoPatron>[
    for (final entrada in conteo.entries)
      ConteoPatron(
        fijo: entrada.key,
        veces: entrada.value,
        total: apariciones,
      ),
  ]..sort((a, b) {
      final porVeces = b.veces.compareTo(a.veces);
      return porVeces != 0 ? porVeces : a.fijo.compareTo(b.fijo);
    });

  return EntornoPatron(
    conteos: lista.length > top ? lista.sublist(0, top) : lista,
    apariciones: apariciones,
    casillas: casillasMaximas,
  );
}
