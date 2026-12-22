import '../core/constants.dart';
import '../models/sorteo.dart';
import 'patron_tabla.dart';
import 'vtp_actions.dart';
import 'vtp_blocks.dart';
import 'vtp_formula_model.dart';
import 'vtp_language.dart';

/// Filtros del buscador de fórmulas: dónde y cuándo se evalúa la fórmula.
///
/// A diferencia de los filtros del buscador de patrones, que aflojan la
/// comparación de un dibujo, estos solo recortan el conjunto de apariciones
/// sobre las que corre la fórmula: en qué loterías, en qué turnos y si el
/// ancla tiene que caer en el mismo día de la semana o del mes.
class FiltrosFormula {
  const FiltrosFormula({
    this.estados = const {},
    this.turnos = const {},
    this.semana = false,
    this.diaMes = false,
  });

  /// Loterías donde se busca. Vacío significa la lotería activa de la tabla.
  final Set<String> estados;

  /// Turnos donde se busca. Vacío significa todos los turnos.
  final Set<String> turnos;

  /// Exige el mismo día de la semana que el ancla de referencia.
  final bool semana;

  /// Exige el mismo día del mes que el ancla de referencia.
  final bool diaMes;

  bool get activo =>
      estados.isNotEmpty || turnos.isNotEmpty || semana || diaMes;
}

/// Una aparición del buscador de fórmulas: un sorteo del histórico que pasó
/// por los filtros, con la rejilla que la fórmula miró y su veredicto.
class AparicionFormula {
  const AparicionFormula({
    required this.estado,
    required this.turno,
    required this.fecha,
    required this.casillas,
    required this.resultado,
  });

  final String estado;
  final String turno;
  final DateTime fecha;

  /// Fijos de la ventana: `A1`…`G14` → fijo. Es la rejilla que se dibuja en
  /// la ventana de resultados.
  final Map<String, String> casillas;

  final VtpResultadoRegla resultado;

  bool get aceptada => resultado.estado == VtpEstadoAparicion.aceptada;
}

/// Resultado completo de una búsqueda con fórmula.
class BusquedaFormula {
  const BusquedaFormula({
    required this.apariciones,
    required this.serie,
  });

  /// Apariciones evaluadas, de la más nueva a la más vieja.
  final List<AparicionFormula> apariciones;

  /// Sorteos de las series donde se buscó.
  final int serie;

  int get aceptadas =>
      apariciones.where((a) => a.aceptada).length;
  int get rechazadas => apariciones
      .where((a) => a.resultado.estado == VtpEstadoAparicion.rechazada)
      .length;
  int get errores => apariciones
      .where((a) => a.resultado.estado == VtpEstadoAparicion.error)
      .length;
}

/// Buscador de fórmulas: recorre el histórico sorteando una rejilla VTP en
/// cada sorteo y evalúa la fórmula compilada.
///
/// La rejilla se arma igual que la del buscador de patrones: el sorteo es el
/// ancla, cada semana una fila y cada turno un bloque de siete columnas; el
/// fijo de cada casilla se lee del índice de su lotería. Solo se publican las
/// casillas que existen en el índice (sin turno ese día, no hay casilla).
class VtpBuscadorFormula {
  const VtpBuscadorFormula();

  /// Semanas de la rejilla que mira la fórmula: igual que la rejilla de
  /// referencia del laboratorio (dos semanas por lotería y turno).
  static const int semanasRejilla = 2;

  /// Busca en el histórico completo según los filtros.
  ///
  /// [referencia] es el sorteo ancla que fija día de semana y día del mes
  /// cuando esos filtros están activos (el sorteo activo de la tabla).
  ///
  /// [patron] es el dibujo de la rejilla del laboratorio: sus casillas
  /// seleccionadas con sus filas (semanas) y columnas (días). La primera del
  /// patrón es el ancla del dibujo y cada sorteo del histórico la recibe en
  /// la misma coordenada, como hace el buscador de patrones con las
  /// coincidencias.
  BusquedaFormula buscar({
    required VtpFormulaCompilada formula,
    required Map<String, Map<int, Map<String, String>>> indices,
    required List<Sorteo> datos,
    required Sorteo referencia,
    required Set<String> patron,
    FiltrosFormula filtros = const FiltrosFormula(),
    int limite = 500,
  }) {
    final semanas = semanasRejilla;
    final estados = filtros.estados.isEmpty
        ? <String>[referencia.state]
        : filtros.estados.toList();
    final regla = const VtpCompiladorVisual().compilarRegla(
      condicion: formula.condicion,
      acciones: formula.acciones,
    );

    final apariciones = <AparicionFormula>[];
    var sorteosDeLaSerie = 0;

    for (final estado in estados) {
      final turnosLoteria = kTurnosPorState[estado] ?? const <String>['M'];
      final indice = indices[estado];
      if (indice == null) continue;
      final turnosBuscados = filtros.turnos.isEmpty
          ? turnosLoteria
          : turnosLoteria
                .where(filtros.turnos.contains)
                .toList(growable: false);
      if (turnosBuscados.isEmpty) continue;

      // Del más nuevo al más viejo: el histórico ya viene ordenado al revés.
      final deLaSerie =
          datos.where((s) => s.state == estado).toList(growable: false)
            ..sort((a, b) => b.orden.compareTo(a.orden));
      for (final sorteo in deLaSerie) {
        if (limite > 0 && apariciones.length >= limite) break;
        if (!turnosBuscados.contains(sorteo.draw)) continue;
        if (filtros.semana &&
            sorteo.fecha?.weekday != referencia.fecha?.weekday) {
          continue;
        }
        if (filtros.diaMes && sorteo.dia != referencia.dia) continue;

        final contexto = _contextoDeSorteo(
          sorteo: sorteo,
          turnos: turnosLoteria,
          semanas: semanas,
          indice: indice,
          patron: patron,
        );
        if (contexto == null) continue;

        final lote = regla.evaluar(<VtpContexto>[contexto]);
        apariciones.add(
          AparicionFormula(
            estado: estado,
            turno: sorteo.draw,
            fecha: sorteo.fecha ?? fechaDeOrden(sorteo.orden),
            casillas: contexto.casillas.map(
              (clave, valor) => MapEntry(clave, valor.valor.toString()),
            ),
            resultado: lote.resultados.first,
          ),
        );
      }
      sorteosDeLaSerie += deLaSerie.where((s) {
        return turnosBuscados.contains(s.draw);
      }).length;
    }

    return BusquedaFormula(apariciones: apariciones, serie: sorteosDeLaSerie);
  }

  /// Construye el contexto VTP de un sorteo: la rejilla de las semanas
  /// alrededor del ancla con los fijos del índice de su lotería.
  ///
  /// Visible para las pruebas del buscador: el cálculo de la rejilla es el
  /// corazón de la búsqueda y se comprueba aparte.
  ///
  /// [patron] (vacío acepta todas) son las casillas dibujadas en la rejilla
  /// del laboratorio: se publican como coordenadas absolutas de la rejilla
  /// del laboratorio para que las referencias de la fórmula —dibujadas sobre
  /// esa misma rejilla— apunten a las casillas correspondientes de esta
  /// aparición. Las casillas que no existen ese día quedan sin valor y una
  /// referencia a ellas produce error aislado, no un invento.
  VtpContexto? contextoDePrueba({
    required Sorteo sorteo,
    required List<String> turnos,
    required int semanas,
    required Map<int, Map<String, String>> indice,
    Set<String> patron = const <String>{},
  }) => _contextoDeSorteo(
    sorteo: sorteo,
    turnos: turnos,
    semanas: semanas,
    indice: indice,
    patron: patron,
  );

  VtpContexto? _contextoDeSorteo({
    required Sorteo sorteo,
    required List<String> turnos,
    required int semanas,
    required Map<int, Map<String, String>> indice,
    required Set<String> patron,
  }) {
    final ancla = sorteo.fecha;
    if (ancla == null) return null;

    final turnoAncla = turnos.indexOf(sorteo.draw);
    if (turnoAncla < 0) return null;

    // El dibujo del laboratorio define su propio marco: la primera casilla
    // seleccionada es el ancla del dibujo y las referencias de la fórmula se
    // escriben sobre ese marco. En cada sorteo del histórico la rejilla se
    // construye con el mismo marco relativo: el sorteo cae donde el dibujo
    // puso su ancla y las demás casillas siguen el mismo desplazamiento.
    final anclaDibujo = patron.isEmpty ? null : _coordenada(patron.first);
    final columnaAnclaDibujo = anclaDibujo?.$1 ?? 0; // A = 0 … G = 6
    final filaAnclaDibujo = anclaDibujo?.$2 ?? 1;
    final semanaAnclaDibujo = (filaAnclaDibujo - 1) ~/ turnos.length;
    final turnoAnclaDibujo = (filaAnclaDibujo - 1) % turnos.length;

    // Fila de la rejilla donde cae el sorteo: la de su turno dentro de la
    // semana de su ancla dibujada.
    final columnaAncla = ancla.weekday % 7; // domingo = 0 … sábado = 6

    final domingoAncla = DateTime(
      ancla.year,
      ancla.month,
      ancla.day - columnaAncla,
    );

    // La rejilla completa del dibujo, corrida al sorteo: cada fila es una
    // semana y cada bloque de siete columnas un turno. La semana de la fila
    // del ancla coincide con la semana del sorteo; las demás se cuentan desde
    // ahí con la distancia que tienen en el dibujo.
    final filasRejilla = semanas * turnos.length;
    final casillas = <String, String>{};
    final referencias = <String, String>{};
    for (var fila = 1; fila <= filasRejilla; fila++) {
      final semanaDibujo = (fila - 1) ~/ turnos.length;
      final turno = turnos[(fila - 1) % turnos.length];
      final domingoFila = sumarDias(
        domingoAncla,
        (semanaDibujo - semanaAnclaDibujo) * 7,
      );
      for (var dia = 0; dia < 7; dia++) {
        final fecha = sumarDias(domingoFila, dia);
        final orden = ordenDeFecha(fecha);
        final fijo = indice[orden]?[turno];
        if (fijo == null || fijo.isEmpty) continue;
        final columna = String.fromCharCode(65 + dia);
        casillas['$columna$fila'] = fijo;
      }
    }

    // Cada casilla dibujada cae a los mismos Δ de semana, turno y columna
    // que tiene en el dibujo respecto de su ancla, sumados al sorteo. Los Δ
    // de columna que cruzan el borde de la semana se convierten en semanas
    // extra, como en el buscador de patrones.
    for (final casilla in patron) {
      final (columna, fila) = _coordenada(casilla);
      final deltaColumna = columna - columnaAnclaDibujo;
      final deltaSemana = (fila - 1) ~/ turnos.length - semanaAnclaDibujo;
      final deltaTurno = (fila - 1) % turnos.length - turnoAnclaDibujo;

      // La casilla destino vive en otra fila de la rejilla cuando cambia el
      // turno; la columna sigue el día del ancla más el delta.
      final filaDestino =
          (semanaAnclaDibujo + deltaSemana) * turnos.length +
          (turnoAncla + deltaTurno) +
          1;
      final domingoFilaDestino = sumarDias(
        domingoAncla,
        deltaSemana * 7,
      );
      final fechaDestino = sumarDias(domingoFilaDestino, columnaAncla + deltaColumna);
      final columnaDestino = fechaDestino.weekday % 7;
      // Si el Δ de columna cruza el borde, la fecha cae en otra semana: la
      // fila destino se corre con el cruce y la columna se relee.
      final cruce = (columnaAncla + deltaColumna) < 0 ||
          (columnaAncla + deltaColumna) > 6;
      final filaConCruce =
          cruce ? filaDestino + (deltaColumna > 0 ? turnos.length : -turnos.length) : filaDestino;
      final columnaConCruce =
          (columnaAncla + deltaColumna + 7) % 7;
      referencias[casilla] =
          '${String.fromCharCode(65 + (cruce ? columnaConCruce : columnaDestino))}'
          '${cruce ? filaConCruce : filaDestino}';
    }

    // El ancla del dibujo tiene que existir: sin fijo ese día y turno no hay
    // aparición.
    if (anclaDibujo != null) {
      final coordenadaAncla = referencias[patron.first];
      if (coordenadaAncla == null ||
          !casillas.containsKey(coordenadaAncla)) {
        return null;
      }
    }

    return VtpContexto(
      casillas: <String, VtpValor>{
        for (final entrada in casillas.entries)
          entrada.key: VtpValor.fijo(entrada.value),
      },
      referenciasRelativas: referencias,
      estado: sorteo.state,
      fecha: ancla,
      turno: sorteo.draw,
      posicion: 1,
    );
  }

  /// `A1` → (0, 1): columna como número y fila tal cual.
  static (int, int) _coordenada(String casilla) {
    final columna = casilla.codeUnitAt(0) - 65;
    final fila = int.parse(casilla.substring(1));
    return (columna, fila);
  }
}
