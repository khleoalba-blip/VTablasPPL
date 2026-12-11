/// Búsqueda de un patrón dibujado a mano en la tabla.
///
/// Un patrón no es una foto de la pantalla: es la **distancia** entre las
/// casillas elegidas. Si dibujás un fijo en M y otro dos días después en E, el
/// patrón es «M en el día 0, E en el día +2», y eso se busca en cualquier
/// semana de cualquier año: no importa que el original haya caído lunes.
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

/// Una aparición del patrón en el historial.
class CoincidenciaPatron {
  const CoincidenciaPatron({
    required this.ordenAncla,
    required this.turnoAncla,
    required this.ordenHasta,
    this.siguienteOrden,
    this.siguienteFijo,
    this.siguienteTurno,
  });

  /// Fecha de la casilla que sirve de ancla.
  final int ordenAncla;
  final String turnoAncla;

  /// Fecha de la última casilla del patrón.
  final int ordenHasta;

  /// Qué salió después, en el mismo turno de la última casilla.
  final int? siguienteOrden;
  final String? siguienteFijo;
  final String? siguienteTurno;

  /// Etiqueta corta: `12/11/26 · M`.
  String get etiqueta => '${formatearOrden(ordenAncla)} · $turnoAncla';

  String get rango {
    if (ordenHasta == ordenAncla) return etiqueta;
    return '${formatearOrden(ordenAncla)} → ${formatearOrden(ordenHasta)}';
  }
}

/// El patrón listo para buscar.
class PatronTabla {
  const PatronTabla({
    required this.estado,
    required this.origen,
    required this.celdas,
  });

  final String estado;

  /// Las casillas como se dibujaron, con sus fechas reales.
  final List<CeldaOrigen> origen;

  /// Las mismas casillas, con la distancia en días respecto del ancla.
  final List<CeldaPatron> celdas;

  int get cantidad => celdas.length;

  int get diasMin => celdas.map((c) => c.dias).reduce((a, b) => a < b ? a : b);
  int get diasMax => celdas.map((c) => c.dias).reduce((a, b) => a > b ? a : b);

  /// Días que abarca el dibujo, contando el ancla.
  int get anchoDias => diasMax - diasMin + 1;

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

  /// Firma estable del patrón, para no repetir búsquedas.
  String get huella =>
      '$estado|${celdas.map((c) => '${c.dias}${c.turno}${c.fijo}').join(',')}';

  /// Arma el patrón a partir de las casillas elegidas. Devuelve `null` si hay
  /// menos de dos casillas distintas: con una sola no hay dibujo que buscar.
  static PatronTabla? construir({
    required String estado,
    required List<CeldaOrigen> elegidas,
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

/// La serie indexada: `aaaammdd` → turno → fijo.
///
/// Se puede construir una vez y reusar: recorrer los 66 000 sorteos en cada
/// búsqueda se nota en un teléfono.
Map<int, Map<String, String>> indiceDeSerie(
  List<Sorteo> datos,
  String estado,
) {
  final mapa = <int, Map<String, String>>{};
  for (final sorteo in datos) {
    if (sorteo.state != estado) continue;
    if (!sorteo.fechaValida || sorteo.fijos.isEmpty) continue;
    (mapa[sorteo.orden] ??= <String, String>{})[sorteo.draw] =
        sorteo.fijos.first;
  }
  return mapa;
}

class _Serie {
  _Serie(this.mapa, this.ordenesPorTurno);

  final Map<int, Map<String, String>> mapa;
  final Map<String, List<int>> ordenesPorTurno;

  factory _Serie.de(Map<int, Map<String, String>> mapa) {
    final ordenes = <String, List<int>>{};
    for (final entrada in mapa.entries) {
      for (final turno in entrada.value.keys) {
        (ordenes[turno] ??= <int>[]).add(entrada.key);
      }
    }
    for (final lista in ordenes.values) {
      lista.sort();
    }
    return _Serie(mapa, ordenes);
  }

  String? fijoEn(int orden, String turno) => mapa[orden]?[turno];

  /// Primer sorteo de ese turno después de `desde`.
  int? siguiente(String turno, int desde) {
    final lista = ordenesPorTurno[turno];
    if (lista == null) return null;
    var bajo = 0;
    var alto = lista.length - 1;
    int? encontrado;
    while (bajo <= alto) {
      final medio = (bajo + alto) ~/ 2;
      if (lista[medio] > desde) {
        encontrado = lista[medio];
        alto = medio - 1;
      } else {
        bajo = medio + 1;
      }
    }
    return encontrado;
  }
}

/// Busca el patrón en toda la serie del estado, de lo más nuevo a lo más viejo.
///
/// Compara por fijo y por distancia: no exige que las casillas caigan en el
/// mismo día de la semana ni en el mismo mes que el dibujo original.
List<CoincidenciaPatron> buscarPatron({
  required List<Sorteo> datos,
  required PatronTabla patron,
  int limite = 500,
  Map<int, Map<String, String>>? indice,
}) {
  final serie = _Serie.de(
    indice ?? indiceDeSerie(datos, patron.estado),
  );
  if (serie.mapa.isEmpty) return <CoincidenciaPatron>[];

  final ancla = patron.celdas.first;
  final ultima = patron.celdas.reduce(
    (a, b) => (a.dias > b.dias ||
            (a.dias == b.dias &&
                ordenDeTurno(patron.estado, a.turno) >
                    ordenDeTurno(patron.estado, b.turno)))
        ? a
        : b,
  );

  // De mayor a menor: el recorrido ya sale de lo más nuevo a lo más viejo.
  final candidatos = <int>[
    for (final orden in serie.mapa.keys)
      if (serie.mapa[orden]!.containsKey(ancla.turno)) orden,
  ]..sort((a, b) => b.compareTo(a));

  // El desplazamiento de cada casilla, ya resuelto a días.
  final desplazamientos = <(int, String, String)>[
    for (final celda in patron.celdas) (celda.dias, celda.turno, celda.fijo),
  ];

  final resultados = <CoincidenciaPatron>[];
  for (final orden in candidatos) {
    final base = fechaDeOrden(orden);
    var cumple = true;
    for (final (dias, turno, fijo) in desplazamientos) {
      final fecha = sumarDias(base, dias);
      if (serie.fijoEn(ordenDeFecha(fecha), turno) != fijo) {
        cumple = false;
        break;
      }
    }
    if (!cumple) continue;

    final fechaUltima = ordenDeFecha(sumarDias(base, ultima.dias));
    final siguiente = serie.siguiente(ultima.turno, fechaUltima);
    resultados.add(
      CoincidenciaPatron(
        ordenAncla: orden,
        turnoAncla: ancla.turno,
        ordenHasta: fechaUltima,
        siguienteOrden: siguiente,
        siguienteFijo:
            siguiente == null ? null : serie.fijoEn(siguiente, ultima.turno),
        siguienteTurno: ultima.turno,
      ),
    );
    if (resultados.length >= limite) break;
  }

  return resultados;
}
