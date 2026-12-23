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
    this.mantenerAspecto = false,
  });

  /// Loterías donde se busca. Vacío significa la lotería activa de la tabla.
  final Set<String> estados;

  /// Turnos donde se busca. Vacío significa todos los turnos de la lotería.
  final Set<String> turnos;

  /// Exige el mismo día de la semana que el ancla de referencia.
  final bool semana;

  /// Exige el mismo día del mes que el ancla de referencia.
  final bool diaMes;

  /// Exige que la figura no cruce el borde de la semana: como en el buscador
  /// de patrones, una casilla que salta de fila deforma el dibujo y con este
  /// filtro la aparición no cuenta.
  final bool mantenerAspecto;

  bool get activo =>
      estados.isNotEmpty || turnos.isNotEmpty || semana || diaMes ||
      mantenerAspecto;

  List<String> get etiquetas => <String>[
        for (final estado in estados) nombreEstado(estado),
        for (final turno in turnos) nombreTurno(turno),
        if (semana) 'Mismo día de semana',
        if (diaMes) 'Mismo día del mes',
        if (mantenerAspecto) 'Mantener aspecto',
      ];

  /// Una línea con los filtros activos, como el resumen del buscador de
  /// patrones.
  String get resumen {
    if (!activo) return 'Se busca en todos los turnos de la lotería activa.';
    final partes = <String>[
      if (estados.isNotEmpty)
        'busca en ${estados.map(nombreEstado).join(', ')}',
      if (turnos.isNotEmpty)
        'turnos ${turnos.map(nombreTurno).join(', ')}',
      if (semana) 'el ancla cae el mismo día de la semana',
      if (diaMes) 'el ancla cae el mismo día del mes',
      if (mantenerAspecto)
        'la figura no cruza el borde de la semana',
    ];
    final texto = partes.join('; ');
    return '${texto[0].toUpperCase()}${texto.substring(1)}.';
  }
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
    this.celdasPatron = const <String>{},
    this.celdaAncla,
    this.celdasMarcadas = const <String>{},
    this.domingoInicial,
  });

  final String estado;
  final String turno;
  final DateTime fecha;

  /// Fijos de la ventana: `A1`…`G14` → fijo. Es la rejilla que se dibuja en
  /// la ventana de resultados.
  final Map<String, String> casillas;

  /// Coordenadas de la rejilla de esta aparición donde cayó el patrón de la
  /// fórmula (las casillas que usa, corridas al ancla de este sorteo).
  final Set<String> celdasPatron;

  /// Coordenada del ancla: la primera casilla usada por la fórmula.
  final String? celdaAncla;

  /// Casillas que marcaron las acciones sobre esta aparición aceptada.
  final Set<String> celdasMarcadas;

  /// Domingo de la primera semana de la rejilla: para rotular los meses.
  final DateTime? domingoInicial;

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
/// La rejilla se arma como la del buscador de patrones: el sorteo es el ancla
/// y la figura entera se corre con él, de modo que cada casilla usada por la
/// fórmula conserva su distancia en días y su distancia de turno. Las filas
/// del dibujo se leen con los turnos de la lotería donde se dibujó (la activa
/// de la tabla) y se trasladan a la lotería donde se busca: Florida y New
/// York no tienen turno Noche, así que una figura dibujada en Georgia se
/// corre entera y las casillas que no caben quedan sin valor (error aislado,
/// nunca un valor inventado). Solo se publican las casillas que existen en el
/// índice (sin turno ese día, no hay casilla).
class VtpBuscadorFormula {
  const VtpBuscadorFormula();

  /// Semanas de la rejilla que mira la fórmula: igual que la rejilla de
  /// referencia del laboratorio (dos semanas por lotería y turno).
  static const int semanasRejilla = 2;

  /// Busca en el histórico completo según los filtros.
  ///
  /// [referencia] es el sorteo ancla que fija día de semana y día del mes
  /// cuando esos filtros están activos (el sorteo activo de la tabla). Su
  /// lotería también fija el marco de turnos con el que se dibujó el patrón.
  ///
  /// [patron] son las casillas usadas por la fórmula, en orden: la primera
  /// es el ancla del dibujo y cada sorteo del histórico la recibe en la
  /// misma coordenada, como hace el buscador de patrones con las
  /// coincidencias.
  BusquedaFormula buscar({
    required VtpFormulaCompilada formula,
    required Map<String, Map<int, Map<String, String>>> indices,
    required List<Sorteo> datos,
    required Sorteo referencia,
    required Iterable<String> patron,
    FiltrosFormula filtros = const FiltrosFormula(),
    int limite = 500,
  }) {
    final semanas = semanasRejilla;
    // Sin loterías elegidas se buscan todas las que hay en los datos: cada
    // una con sus propios turnos. La referencia solo fija el marco con el que
    // se dibujó el patrón (y el día de la semana o del mes si se pide).
    final estados = filtros.estados.isEmpty
        ? <String>[
            for (final estado in kEstados)
              if (indices.containsKey(estado)) estado,
          ]
        : filtros.estados.toList();
    final turnosReferencia =
        kTurnosPorState[referencia.state] ?? const <String>['M'];
    final regla = const VtpCompiladorVisual().compilarRegla(
      declaraciones: formula.declaraciones,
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

        final rejilla = _contextoDeSorteo(
          sorteo: sorteo,
          turnos: turnosLoteria,
          turnosReferencia: turnosReferencia,
          semanas: semanas,
          indice: indice,
          patron: patron,
          mantenerAspecto: filtros.mantenerAspecto,
        );
        if (rejilla == null) continue;
        final contexto = rejilla.contexto;

        final lote = regla.evaluar(<VtpContexto>[contexto]);
        final resultado = lote.resultados.first;
        apariciones.add(
          AparicionFormula(
            estado: estado,
            turno: sorteo.draw,
            fecha: sorteo.fecha ?? fechaDeOrden(sorteo.orden),
            casillas: contexto.casillas.map(
              (clave, valor) => MapEntry(clave, valor.valor.toString()),
            ),
            celdasPatron: <String>{
              for (final destino in contexto.referenciasRelativas.values)
                if (contexto.casillas.containsKey(destino)) destino,
            },
            celdaAncla: patron.isEmpty
                ? null
                : contexto.referenciasRelativas[patron.first],
            celdasMarcadas: _celdasMarcadas(resultado, contexto),
            domingoInicial: rejilla.domingoInicial,
            resultado: resultado,
          ),
        );
      }
      sorteosDeLaSerie += deLaSerie.where((s) {
        return turnosBuscados.contains(s.draw);
      }).length;
    }

    // De la más nueva a la más vieja, entre loterías también.
    apariciones.sort((a, b) {
      final porFecha = b.fecha.compareTo(a.fecha);
      if (porFecha != 0) return porFecha;
      final porEstado = a.estado.compareTo(b.estado);
      if (porEstado != 0) return porEstado;
      return ordenDeTurno(a.estado, a.turno)
          .compareTo(ordenDeTurno(b.estado, b.turno));
    });

    return BusquedaFormula(apariciones: apariciones, serie: sorteosDeLaSerie);
  }

  /// Casillas de la rejilla de la aparición que las acciones Marcar tocaram.
  static Set<String> _celdasMarcadas(
    VtpResultadoRegla resultado,
    VtpContexto contexto,
  ) {
    if (resultado.marcas.isEmpty) return const <String>{};
    final salida = <String>{};
    for (final marca in resultado.marcas) {
      final base = marca.referencia.contains('.')
          ? marca.referencia.substring(0, marca.referencia.indexOf('.'))
          : marca.referencia;
      final destino = contexto.referenciasRelativas[base];
      if (destino != null && contexto.casillas.containsKey(destino)) {
        salida.add(destino);
      }
    }
    return salida;
  }

  /// Construye el contexto VTP de un sorteo: la rejilla de las semanas
  /// alrededor del ancla con los fijos del índice de su lotería.
  ///
  /// Visible para las pruebas del buscador: el cálculo de la rejilla es el
  /// corazón de la búsqueda y se comprueba aparte.
  ///
  /// [patron] (vacío acepta todas) son las casillas usadas por la fórmula,
  /// en orden: se publican como coordenadas de la rejilla de esta aparición
  /// para que las referencias de la fórmula —dibujadas sobre la rejilla del
  /// laboratorio— apunten a las casillas correspondientes. Las casillas que
  /// no existen ese día quedan sin valor y una referencia a ellas produce
  /// error aislado, no un invento.
  VtpContexto? contextoDePrueba({
    required Sorteo sorteo,
    required List<String> turnos,
    required int semanas,
    required Map<int, Map<String, String>> indice,
    Set<String> patron = const <String>{},
  }) =>
      _contextoDeSorteo(
        sorteo: sorteo,
        turnos: turnos,
        turnosReferencia: turnos,
        semanas: semanas,
        indice: indice,
        patron: patron,
      )?.contexto;

  _RejillaAparicion? _contextoDeSorteo({
    required Sorteo sorteo,
    required List<String> turnos,
    required List<String> turnosReferencia,
    required int semanas,
    required Map<int, Map<String, String>> indice,
    required Iterable<String> patron,
    bool mantenerAspecto = false,
  }) {
    final ancla = sorteo.fecha;
    if (ancla == null) return null;

    final turnoAncla = turnos.indexOf(sorteo.draw);
    if (turnoAncla < 0) return null;

    // El dibujo del laboratorio se hizo mirando los turnos de la lotería
    // activa: sus filas se leen por bloques de `turnosReferencia.length`.
    // En el sorteo la figura entera se corre al ancla, como en el buscador
    // de patrones: la primera casilla usada cae donde el sorteo y las demás
    // siguen la misma distancia de días y de turno.
    final anclaDibujo = patron.isEmpty ? null : _coordenada(patron.first);
    final columnaAnclaDibujo = anclaDibujo?.$1 ?? 0; // A = 0 … G = 6
    final filaAnclaDibujo = anclaDibujo?.$2 ?? 1;
    final semanaAnclaDibujo =
        (filaAnclaDibujo - 1) ~/ turnosReferencia.length;
    final turnoAnclaDibujo =
        (filaAnclaDibujo - 1) % turnosReferencia.length;

    final columnaAncla = ancla.weekday % 7; // domingo = 0 … sábado = 6

    // Distancias de cada casilla del dibujo respecto del ancla, en el marco
    // de la lotería donde se dibujó.
    final distancias = <(String, int, int)>[
      for (final casilla in patron)
        (
          casilla,
          ((_coordenada(casilla).$2 - 1) ~/ turnosReferencia.length) -
              semanaAnclaDibujo, // Δ semanas
          _coordenada(casilla).$1 - columnaAnclaDibujo, // Δ columnas
        ),
    ];

    // Mantener aspecto: ninguna casilla puede cruzar el borde de la semana
    // (columna del ancla + Δcol fuera de 0…6), igual que en el buscador de
    // patrones: una casilla que salta de fila deforma la figura.
    if (mantenerAspecto) {
      for (final (_, _, deltaColumna) in distancias) {
        final columna = columnaAncla + deltaColumna;
        if (columna < 0 || columna > 6) return null;
      }
    }

    // Bloques de semana que ocupa la rejilla: la ventana de siempre, estirada
    // para que quepa el dibujo corrido. El ancla del dibujo cae en el bloque
    // donde estaba en el dibujo y las demás casillas siguen su distancia.
    var bloqueMinimo = 0;
    var bloqueMaximo = semanas - 1;
    for (final (_, deltaSemana, deltaColumna) in distancias) {
      // Piso de la división: una columna que cruza el borde de la semana corre
      // el bloque entero (−6 → bloque −1, +7 → bloque +1).
      final cruce = _piso(columnaAncla + deltaColumna, 7);
      final bloque = semanaAnclaDibujo + deltaSemana + cruce;
      if (bloque < bloqueMinimo) bloqueMinimo = bloque;
      if (bloque > bloqueMaximo) bloqueMaximo = bloque;
    }
    final totalFilas = (bloqueMaximo - bloqueMinimo + 1) * turnos.length;

    final domingoAncla = DateTime(
      ancla.year,
      ancla.month,
      ancla.day - columnaAncla,
    );

    // La rejilla completa: cada fila es una semana y cada bloque de siete
    // columnas un turno de la lotería donde se busca. El bloque 0 del dibujo
    // cae `bloqueMinimo` semanas antes del domingo del ancla.
    final casillas = <String, String>{};
    for (var fila = 1; fila <= totalFilas; fila++) {
      final bloque = (fila - 1) ~/ turnos.length + bloqueMinimo;
      final turno = turnos[(fila - 1) % turnos.length];
      final domingoFila =
          sumarDias(domingoAncla, (bloque - semanaAnclaDibujo) * 7);
      for (var dia = 0; dia < 7; dia++) {
        final fecha = sumarDias(domingoFila, dia);
        final orden = ordenDeFecha(fecha);
        final fijo = indice[orden]?[turno];
        if (fijo == null || fijo.isEmpty) continue;
        final columna = String.fromCharCode(65 + dia);
        casillas['$columna$fila'] = fijo;
      }
    }

    // Cada casilla usada cae a los mismos Δ de días y de turno que tiene en
    // el dibujo respecto de su ancla, sumados al sorteo. El Δ de columnas
    // puede cruzar el borde de la semana: el bloque lo absorbe con el piso.
    final referencias = <String, String>{};
    for (final (casilla, deltaSemana, deltaColumna) in distancias) {
      final (_, filaDibujo) = _coordenada(casilla);
      final deltaTurno =
          (filaDibujo - 1) % turnosReferencia.length - turnoAnclaDibujo;
      final turnoDestino = turnoAncla + deltaTurno;
      if (turnoDestino < 0 || turnoDestino >= turnos.length) {
        // Este turno no existe en la lotería donde se busca (Florida y New
        // York no tienen Noche): la casilla queda apuntando a una coordenada
        // imposible, así leerla produce el error aislado de «sin valor» en
        // vez de leer otra casilla que no es la del dibujo.
        referencias[casilla] = _casillaSinValor;
        continue;
      }
      final cruce = _piso(columnaAncla + deltaColumna, 7);
      final bloqueDestino = semanaAnclaDibujo + deltaSemana + cruce;
      final columnaDestino = (columnaAncla + deltaColumna) % 7;
      final filaDestino =
          (bloqueDestino - bloqueMinimo) * turnos.length + turnoDestino + 1;
      referencias[casilla] =
          '${String.fromCharCode(65 + columnaDestino)}$filaDestino';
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

    return _RejillaAparicion(
      VtpContexto(
        casillas: <String, VtpValor>{
          for (final entrada in casillas.entries)
            entrada.key: VtpValor.fijo(entrada.value),
        },
        referenciasRelativas: referencias,
        estado: sorteo.state,
        fecha: ancla,
        turno: sorteo.draw,
        posicion: 1,
      ),
      sumarDias(domingoAncla, (bloqueMinimo - semanaAnclaDibujo) * 7),
    );
  }

  /// Casilla imposible: las rejillas reales tienen a lo sumo unas decenas de
  /// filas, así que esta coordenada nunca existe. Apuntan acá las casillas
  /// del dibujo cuyo turno no existe en la lotería donde se busca.
  static const String _casillaSinValor = 'G999';

  /// `A1` → (0, 1): columna como número y fila tal cual.
  static (int, int) _coordenada(String casilla) {
    final columna = casilla.codeUnitAt(0) - 65;
    final fila = int.parse(casilla.substring(1));
    return (columna, fila);
  }

  /// División con piso: Dart trunca hacia cero y los cruces de semana son
  /// negativos (−6 días → bloque −1).
  static int _piso(int dividendo, int divisor) =>
      (dividendo - dividendo % divisor) ~/ divisor;
}

/// La rejilla que armó el buscador para un sorteo: el contexto VTP y el
/// domingo de su primera semana (para rotular los meses al dibujarla).
class _RejillaAparicion {
  const _RejillaAparicion(this.contexto, this.domingoInicial);

  final VtpContexto contexto;
  final DateTime domingoInicial;
}
