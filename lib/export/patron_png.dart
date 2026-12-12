import 'dart:ui' show Color;

import '../logic/patron_tabla.dart';
import '../logic/tabla_model.dart';

const Color _azul = Color(0xFF2F5597);
const Color _azulClaro = Color(0xFF6085BF);
const Color _gris = Color(0xFFEEEEEE);

/// Arma la tabla del PNG: una fila por aparición, con el fijo que cayó en cada
/// casilla del dibujo y lo que salió en el objetivo.
///
/// Se exportan completas las apariciones que entran en la ventana; si hay más
/// se corta y se avisa en el pie, porque una imagen de diez mil píxeles no se
/// puede leer.
TablaExportable tablaDePatron({
  required PatronTabla patron,
  required List<CoincidenciaPatron> coincidencias,
  required Map<String, Map<int, Map<String, String>>> indices,
  required String etiquetaFiltros,
  int maximo = 120,
}) {
  final celdas = patron.celdas;
  final filas = <List<CeldaTabla>>[];

  // Cabecera: una columna por casilla del dibujo.
  filas.add(<CeldaTabla>[
    const CeldaTabla(
      texto: '#',
      fondo: _azul,
      colorTexto: Color(0xFFFFFFFF),
      negrita: true,
    ),
    const CeldaTabla(
      texto: 'Fecha',
      fondo: _azul,
      colorTexto: Color(0xFFFFFFFF),
      negrita: true,
    ),
    const CeldaTabla(
      texto: 'Serie',
      fondo: _azul,
      colorTexto: Color(0xFFFFFFFF),
      negrita: true,
    ),
    for (final celda in celdas)
      CeldaTabla(
        texto: '${celda.turno} ${_dia(patron, celda)}',
        fondo: _azulClaro,
        colorTexto: const Color(0xFFFFFFFF),
        negrita: true,
      ),
    if (patron.objetivo != null)
      const CeldaTabla(
        texto: 'Objetivo',
        fondo: _azulClaro,
        colorTexto: Color(0xFFFFFFFF),
        negrita: true,
      ),
  ]);

  final lista = coincidencias.length > maximo
      ? coincidencias.sublist(0, maximo)
      : coincidencias;

  for (var i = 0; i < lista.length; i++) {
    final coincidencia = lista[i];
    final indice = indices[coincidencia.estado] ?? const <int, Map<String, String>>{};
    final base = fechaDeOrden(coincidencia.ordenAncla);

    filas.add(<CeldaTabla>[
      CeldaTabla(
        texto: '${i + 1}',
        fondo: _gris,
        negrita: true,
      ),
      CeldaTabla(
        texto: coincidencia.rango,
        fondo: i.isEven ? const Color(0xFFFFFFFF) : const Color(0xFFF7F9FC),
      ),
      CeldaTabla(
        texto: coincidencia.serie,
        fondo: i.isEven ? const Color(0xFFFFFFFF) : const Color(0xFFF7F9FC),
      ),
      for (final celda in celdas)
        CeldaTabla(
          texto: indice[ordenDeFecha(sumarDias(base, celda.dias))]?[celda.turno] ?? '',
          fondo: i.isEven ? const Color(0xFFEFF6FF) : const Color(0xFFDBEAFE),
          negrita: true,
        ),
      if (patron.objetivo != null)
        CeldaTabla(
          texto: coincidencia.objetivoFijo ?? '—',
          fondo: const Color(0xFFFFF7E6),
          negrita: true,
        ),
    ]);
  }

  if (coincidencias.length > maximo) {
    filas.add(<CeldaTabla>[
      CeldaTabla(
        texto: 'Se exportan las $maximo apariciones más recientes de '
            '${coincidencias.length}.',
        span: 3 + celdas.length + (patron.objetivo != null ? 1 : 0),
        fondo: const Color(0xFFFFFBEB),
        colorTexto: const Color(0xFF92400E),
      ),
    ]);
  }

  return TablaExportable(
    titulo: 'Patrón ${patron.estado} · ${patron.cantidad} casillas · '
        '${coincidencias.length} apariciones'
        '${etiquetaFiltros.isEmpty ? '' : ' · $etiquetaFiltros'}',
    anchos: <double>[
      30,
      92,
      44,
      for (var i = 0; i < celdas.length; i++) 46,
      if (patron.objetivo != null) 54,
    ],
    altoFila: 22,
    filas: filas,
    fondoTitulo: const Color(0xFFFFFFFF),
    colorTitulo: _azul,
  );
}

String _dia(PatronTabla patron, CeldaPatron celda) {
  final fecha = sumarDias(fechaDeOrden(patron.origen.first.orden), celda.dias);
  return '${fecha.day.toString().padLeft(2, '0')}/'
      '${fecha.month.toString().padLeft(2, '0')}';
}
