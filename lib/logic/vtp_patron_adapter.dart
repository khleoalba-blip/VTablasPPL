import '../core/constants.dart';
import 'patron_tabla.dart';
import 'vtp_language.dart';

/// Construye el contexto VTP de una aparición concreta del patrón.
///
/// [valoresCasillas] contiene los fijos de la rejilla coincidente, indexados
/// por coordenadas de esa rejilla (por ejemplo, D4 → 82).
/// [referenciasRelativas] relaciona las coordenadas del patrón original con
/// las coordenadas equivalentes de ESTA coincidencia (A2 → D4).
///
/// El llamador debe calcular el mapa sobre la rejilla coincidente, no reutilizar
/// las coordenadas físicas del dibujo original. Así cada aparición conserva
/// sus propios datos y metadatos.
class VtpAdaptadorCoincidencia {
  const VtpAdaptadorCoincidencia._();

  /// Deriva los valores y referencias directamente del patrón y la aparición.
  ///
  /// La coordenada de columna representa el día de la semana (A=domingo,
  /// G=sábado). Cada semana reserva una fila por turno. Por eso, cuando la
  /// coincidencia cae en otro día o desplaza los turnos, las referencias se
  /// vuelven a calcular usando la rejilla de ESA coincidencia.
  ///
  /// Solo se publican las casillas que forman el patrón; una referencia a otra
  /// casilla no disponible produce un error en vez de inventar un valor.
  static VtpContexto desdePatron({
    required PatronTabla patron,
    required CoincidenciaPatron coincidencia,
    required Map<String, Map<int, Map<String, String>>> indices,
    required int posicion,
  }) {
    if (patron.celdas.isEmpty || patron.turnos.isEmpty ||
        coincidencia.turnos.isEmpty) {
      throw const VtpError('El patrón o la rejilla coincidente no tiene casillas.');
    }

    final turnosDestino =
        kTurnosPorState[coincidencia.estado] ?? const <String>['M'];
    final indiceTurnoOrigen = turnosDestino.indexOf(patron.celdas.first.turno);
    final indiceTurnoDestino = turnosDestino.indexOf(coincidencia.turno);
    if (indiceTurnoOrigen < 0 || indiceTurnoDestino < 0) {
      throw const VtpError('No se pudo relacionar el turno del patrón con la coincidencia.');
    }
    final corrimientoTurno = indiceTurnoDestino - indiceTurnoOrigen;
    final indice = indices[coincidencia.estado];
    if (indice == null) {
      throw VtpError('No hay índice disponible para ${coincidencia.estado}.');
    }

    final anclaOrigen = fechaDeOrden(patron.origen.first.orden);
    final anclaDestino = fechaDeOrden(coincidencia.ordenAncla);
    final valores = <String, String>{};
    final referencias = <String, String>{};

    for (final celda in patron.celdas) {
      final turnoOrigen = patron.turnos.indexOf(celda.turno);
      final turnoDestino = turnoDesplazado(
        turnosDestino,
        celda.turno,
        corrimientoTurno,
      );
      if (turnoOrigen < 0 || turnoDestino == null ||
          !coincidencia.turnos.contains(turnoDestino)) {
        throw VtpError('No se pudo ubicar el turno de la casilla ${celda.turno} en la coincidencia.');
      }

      final fechaOrigen = sumarDias(anclaOrigen, celda.dias);
      final fechaDestino = sumarDias(anclaDestino, celda.dias);
      final ordenDestino = ordenDeFecha(fechaDestino);
      final claveDestino = '$ordenDestino|$turnoDestino';
      if (!coincidencia.claves.contains(claveDestino)) {
        throw VtpError('La casilla ${formatearOrden(ordenDestino)} $turnoDestino no pertenece a esta coincidencia.');
      }
      final fijo = indice[ordenDestino]?[turnoDestino];
      if (fijo == null || fijo.isEmpty) {
        throw VtpError('No hay un fijo disponible para ${formatearOrden(ordenDestino)} $turnoDestino.');
      }

      final origen = _coordenada(
        fechaOrigen,
        anclaOrigen,
        turnoOrigen,
        patron.turnos.length,
      );
      final destino = _coordenada(
        fechaDestino,
        anclaDestino,
        coincidencia.turnos.indexOf(turnoDestino),
        coincidencia.turnos.length,
      );
      valores[destino] = fijo;
      referencias[origen] = destino;
    }

    return crear(
      coincidencia: coincidencia,
      valoresCasillas: valores,
      referenciasRelativas: referencias,
      posicion: posicion,
    );
  }

  static String _coordenada(
    DateTime fecha,
    DateTime ancla,
    int indiceTurno,
    int cantidadTurnos,
  ) {
    DateTime domingo(DateTime fecha) => DateTime(
      fecha.year,
      fecha.month,
      fecha.day - (fecha.weekday % 7),
    );

    final semanas = domingo(fecha).difference(domingo(ancla)).inDays ~/ 7;
    final fila = semanas * cantidadTurnos + indiceTurno + 1;
    final columna = fecha.weekday % 7;
    if (fila < 1 || columna < 0 || columna > 6) {
      throw const VtpError('La coordenada calculada queda fuera de la rejilla VTP.');
    }
    return '${String.fromCharCode(65 + columna)}$fila';
  }

  static VtpContexto crear({
    required CoincidenciaPatron coincidencia,
    required Map<String, String> valoresCasillas,
    required Map<String, String> referenciasRelativas,
    required int posicion,
  }) {
    final casillas = <String, VtpValor>{};
    for (final entrada in valoresCasillas.entries) {
      final referencia = _normalizarReferencia(entrada.key);
      casillas[referencia] = VtpValor.fijo(entrada.value.trim());
    }

    final relativas = <String, String>{};
    for (final entrada in referenciasRelativas.entries) {
      final origen = _normalizarReferencia(entrada.key);
      final destino = _normalizarReferencia(entrada.value);
      if (!casillas.containsKey(destino)) {
        throw VtpError(
          'La casilla coincidente $destino no tiene un valor disponible.',
        );
      }
      relativas[origen] = destino;
    }

    return VtpContexto(
      casillas: casillas,
      referenciasRelativas: relativas,
      fecha: fechaDeOrden(coincidencia.ordenAncla),
      turno: coincidencia.turno,
      posicion: posicion,
    );
  }

  static String _normalizarReferencia(String referencia) {
    final normalizada = referencia.trim().toUpperCase();
    if (!RegExp(r'^[A-G][1-9][0-9]*$').hasMatch(normalizada)) {
      throw VtpError('Coordenada de rejilla no válida: $referencia.');
    }
    return normalizada;
  }
}
