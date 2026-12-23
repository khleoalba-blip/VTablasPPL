import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/color_engine.dart';
import '../logic/patron_tabla.dart';
import 'imagen_tabla.dart' show logoExportacion;
import 'pdf_imagenes.dart';

/// Medidas de la imagen. Todo se dibuja en píxeles lógicos y el lienzo se
/// escala al final, así lo que se mide es lo que se pinta.
const double _ancho = 720;
const double _margen = 24;
const double _padTarjeta = 12;
const double _altoPie = 54;

/// Alto máximo de una sola imagen. Si el contenido no entra, se reparte en
/// páginas por tarjetas (nunca cortando una) y se entrega un PDF.
const double _altoMaxPng = 2000;
const double _altoPagina = 1400;

/// Medidas de la rejilla de meses con turnos (la de Cubabingo).
const double _anchoDia = 34;
const double _altoFila = 22;
const double _altoMes = 16;
const double _altoTurno = 14;

const Color _tinta = Color(0xFF0F172A);
const Color _gris = Color(0xFF64748B);
const Color _azul = Color(0xFF0E63C4);
const Color _borde = Color(0xFFE2E8F0);
const Color _ambar = Color(0xFFB45309);
const Color _ambarClaro = Color(0xFFFFF7E6);

/// Lo que se exportó: los bytes y si son PDF (varias páginas) o una imagen.
class PatronExportado {
  const PatronExportado({
    required this.bytes,
    required this.pdf,
    this.paginas = 1,
  });

  final Uint8List bytes;
  final bool pdf;
  final int paginas;

  String get extension => pdf ? 'pdf' : 'png';
}

/// Dibuja la búsqueda de patrones como se ve en la ventana de resultados,
/// pero con la rejilla de meses y turnos: el dibujo arriba y una tarjeta por
/// aparición, con su región de la tabla.
///
/// Si el contenido entra en una imagen se devuelve un PNG; si es demasiado
/// alto, se reparte en páginas por tarjetas (ninguna queda cortada) y se
/// devuelve un PDF.
Future<PatronExportado> exportarPatron({
  required PatronTabla patron,
  required List<CoincidenciaPatron> coincidencias,
  required Map<String, Map<int, Map<String, String>>> indices,
  required FiltrosPatron filtros,
  required Color? Function(String) colorDe,
  required int sorteosBuscados,
  int vista = 1,
  int maximo = 20,
  double escala = 2.0,
}) async {
  final estado = nombreEstado(patron.estado);
  final bloques = <_Bloque>[];

  // --- cabecera -------------------------------------------------------------
  final cab = _Pintor();
  cab.texto(
    'Patrón $estado · ${patron.cantidad} casillas',
    tamano: 20,
    negrita: true,
  );
  cab.hueco(4);
  final turnosTexto = patron.turnos.map(nombreTurno).join(', ');
  cab.texto(
    'Dibujo original: ${formatearOrden(patron.origen.first.orden)} → '
    '${formatearOrden(patron.origen.last.orden)} · turnos $turnosTexto',
    tamano: 11,
    color: _gris,
  );
  final objetivo = patron.objetivo;
  if (objetivo != null) {
    final fijo = objetivo.fijo.isEmpty ? 'casilla vacía' : objetivo.fijo;
    cab.texto(
      'Objetivo: $fijo · ${nombreTurno(objetivo.turno)} '
      '${formatearOrden(objetivo.orden)}',
      tamano: 11,
      color: _ambar,
      negrita: true,
    );
  }
  if (filtros.activo) {
    cab.texto(
      'Filtros: ${filtros.etiquetas.join(' · ')}',
      tamano: 11,
      color: _azul,
      negrita: true,
    );
  }
  bloques.add(_bloqueDe(cab, hueco: 10));

  // --- el dibujo, en su región de la tabla de meses con turnos -------------
  final clavesDibujo = <String>{
    for (final celda in patron.origen) '${celda.orden}|${celda.turno}',
  };
  final objetivoClave =
      objetivo == null ? null : '${objetivo.orden}|${objetivo.turno}';
  final regionDibujo = vista == 0
      ? _regionCubabingo(
          estado: patron.estado,
          claves: clavesDibujo,
          objetivo: objetivoClave,
        )
      : null;
  final ventanaDibujo = vista == 1 ? ventanaDePatron(patron) : null;
  final turnosDibujo = patron.turnos;
  final altoRegionDibujo = vista == 0
      ? regionDibujo!.alto
      : _RegionTurnos(ventanaDibujo!.$1, ventanaDibujo.$2, turnosDibujo).alto;
  final altoDibujo = _padTarjeta * 2 + 18 + altoRegionDibujo;
  bloques.add(
    _Bloque(
      altoDibujo + 12,
      (canvas, y) {
        canvas.save();
        canvas.translate(0, y);
        _tarjetaMarco(canvas, altoDibujo);
        _texto(
          canvas,
          'Patrón dibujado',
          const Offset(_margen + _padTarjeta, _padTarjeta),
          tamano: 12,
          color: _tinta,
          negrita: true,
        );
        _textoDerecha(
          canvas,
          '$estado · ${patron.cantidad} casillas',
          _ancho - _margen - _padTarjeta,
          _padTarjeta + 1,
          tamano: 10,
          color: _azul,
          negrita: true,
        );
        if (vista == 0) {
          _dibujarRegion(
            canvas,
            regionDibujo!,
            indice: indices[patron.estado] ?? const <int, Map<String, String>>{},
            claves: clavesDibujo,
            objetivo: objetivoClave,
            colorDe: colorDe,
            x: _margen + _padTarjeta,
            y: _padTarjeta + 18,
          );
        } else {
          _dibujarRegionTurnos(
            canvas,
            _RegionTurnos(ventanaDibujo!.$1, ventanaDibujo.$2, turnosDibujo),
            indice: indices[patron.estado] ?? const <int, Map<String, String>>{},
            claves: clavesDibujo,
            objetivo: objetivoClave,
            entorno: anilloDePatron(patron).map((e) {
              final base = fechaDeOrden(patron.origen.first.orden);
              return '${ordenDeFecha(sumarDias(base, e.$1))}|${e.$2}';
            }).toSet(),
            colorDe: colorDe,
            x: _margen + _padTarjeta,
            y: _padTarjeta + 18,
          );
        }
        canvas.restore();
      },
    ),
  );

  // --- lo que dicen todas las apariciones juntas ---------------------------
  final objetivos = objetivosDe(coincidencias);
  if (objetivos.isNotEmpty) {
    bloques.add(
      _bloqueConteos(
        titulo: 'Objetivos',
        detalle:
            'Lo que salió en la casilla objetivo, de más a menos repetido.',
        conteos: objetivos,
      ),
    );
  }

  final entorno = vista == 1
      ? entornoDe(
          patron: patron,
          coincidencias: coincidencias,
          indices: indices,
        )
      : EntornoPatron.nada;
  if (!entorno.vacio) {
    bloques.add(
      _bloqueConteos(
        titulo: 'Entorno del dibujo',
        detalle: 'Los fijos de las ${entorno.casillas} casillas vecinas del '
            'dibujo, en las ${entorno.apariciones} apariciones.',
        conteos: entorno.conteos,
      ),
    );
  }

  // --- cuántas apariciones y sobre qué se buscó -----------------------------
  final cuenta = _Pintor();
  cuenta.texto(
    '${coincidencias.length} '
    '${coincidencias.length == 1 ? 'aparición' : 'apariciones'} · '
    '$sorteosBuscados sorteos de $estado',
    tamano: 12,
    negrita: true,
  );
  cuenta.hueco(6);
  cuenta.aviso(
    'Que el dibujo se repita es un hecho histórico: no cambia la probabilidad '
    'del próximo sorteo.',
  );
  bloques.add(_bloqueDe(cuenta, hueco: 12));

  // --- una tarjeta por aparición --------------------------------------------
  final visibles = coincidencias.length > maximo
      ? coincidencias.sublist(0, maximo)
      : coincidencias;
  for (final coincidencia in visibles) {
    final clavesC = coincidencia.claves;
    final hayObjetivo = coincidencia.objetivoTurno != null &&
        coincidencia.ordenObjetivo != null;
    final objetivoC = hayObjetivo
        ? '${coincidencia.ordenObjetivo}|${coincidencia.objetivoTurno}'
        : null;
    final region = vista == 0
        ? _regionCubabingo(
            estado: coincidencia.estado,
            claves: clavesC,
            objetivo: objetivoC,
          )
        : null;
    final ventana = vista == 1
        ? ventanaDeCoincidencia(patron, coincidencia)
        : null;
    final regionTurnos = vista == 1
        ? _RegionTurnos(ventana!.$1, ventana.$2, coincidencia.turnos)
        : null;
    final altoCaja = vista == 0 ? region!.alto : regionTurnos!.alto;
    final entornoCoincidencia = anilloDeCoincidencia(coincidencia);
    final altoTarjeta =
        _padTarjeta * 2 + 18 + altoCaja + (hayObjetivo ? 18 : 0);

    bloques.add(
      _Bloque(
        altoTarjeta + 10,
        (canvas, y) {
          canvas.save();
          canvas.translate(0, y);
          _tarjetaMarco(canvas, altoTarjeta);
          _texto(
            canvas,
            coincidencia.rango,
            const Offset(_margen + _padTarjeta, _padTarjeta),
            tamano: 11,
            color: _tinta,
            negrita: true,
          );
          _textoDerecha(
            canvas,
            '${nombreEstado(coincidencia.estado)} · '
            '${nombreTurno(coincidencia.turno)}',
            _ancho - _margen - _padTarjeta,
            _padTarjeta + 1,
            tamano: 10,
            color: _azul,
            negrita: true,
          );
          if (vista == 0) {
            _dibujarRegion(
              canvas,
              region!,
              indice: indices[coincidencia.estado] ??
                  const <int, Map<String, String>>{},
              claves: clavesC,
              objetivo: objetivoC,
              colorDe: colorDe,
              x: _margen + _padTarjeta,
              y: _padTarjeta + 18,
            );
          } else {
            _dibujarRegionTurnos(
              canvas,
              regionTurnos!,
              indice: indices[coincidencia.estado] ??
                  const <int, Map<String, String>>{},
              claves: clavesC,
              objetivo: objetivoC,
              entorno: entornoCoincidencia,
              colorDe: colorDe,
              x: _margen + _padTarjeta,
              y: _padTarjeta + 18,
            );
          }
          if (hayObjetivo) {
            final fijo = coincidencia.objetivoFijo;
            final que = fijo == null || fijo.isEmpty ? 'vacío' : fijo;
            _texto(
              canvas,
              'Objetivo: $que · ${nombreTurno(coincidencia.objetivoTurno!)} '
              '${formatearOrden(coincidencia.ordenObjetivo ?? 0)}',
              Offset(
                _margen + _padTarjeta,
                _padTarjeta + 18 + altoCaja + 3,
              ),
              tamano: 10,
              color: _ambar,
              negrita: true,
            );
          }
          canvas.restore();
        },
      ),
    );
  }

  if (coincidencias.length > maximo) {
    final cola = _Pintor();
    cola.texto(
      'Se muestran las $maximo apariciones más recientes de '
      '${coincidencias.length}.',
      tamano: 10,
      color: _gris,
    );
    bloques.add(_bloqueDe(cola, hueco: 8));
  }

  // --- reparto: una imagen o varias páginas ---------------------------------
  var altoTotal = 0.0;
  for (final bloque in bloques) {
    altoTotal += bloque.alto;
  }
  final altoLienzo = altoTotal + _altoPie + _margen;

  if (altoLienzo <= _altoMaxPng) {
    final imagen = await _pintarPagina(bloques, altoLienzo, escala);
    final data = await imagen.toByteData(format: ui.ImageByteFormat.png);
    imagen.dispose();
    if (data == null) {
      throw Exception('No se pudo generar la imagen del patrón.');
    }
    return PatronExportado(
      bytes: data.buffer.asUint8List(),
      pdf: false,
    );
  }

  // Demasiado alto: se reparte en páginas por tarjetas y se arma el PDF.
  final paginas = <List<_Bloque>>[];
  var actual = <_Bloque>[];
  var altoActual = 0.0;
  for (final bloque in bloques) {
    if (actual.isNotEmpty && altoActual + bloque.alto > _altoPagina) {
      paginas.add(actual);
      actual = <_Bloque>[];
      altoActual = 0.0;
    }
    actual.add(bloque);
    altoActual += bloque.alto;
  }
  if (actual.isNotEmpty) paginas.add(actual);

  final hojas = <HojaRgb>[];
  for (final pagina in paginas) {
    var alto = 0.0;
    for (final bloque in pagina) {
      alto += bloque.alto;
    }
    final altoHoja = alto + _altoPie + _margen;
    final imagen = await _pintarPagina(pagina, altoHoja, 1.5);
    final data = await imagen.toByteData(format: ui.ImageByteFormat.rawRgba);
    final anchoPx = imagen.width;
    final altoPx = imagen.height;
    imagen.dispose();
    if (data == null) {
      throw Exception('No se pudo generar la página del patrón.');
    }
    hojas.add(
      HojaRgb(
        ancho: anchoPx,
        alto: altoPx,
        rgb: comprimirRgb(data.buffer.asUint8List()),
      ),
    );
  }
  return PatronExportado(
    bytes: pdfDeHojas(hojas),
    pdf: true,
    paginas: hojas.length,
  );
}

/// El PNG de una sola imagen. Si el contenido es muy alto, devuelve el PDF:
/// usar [exportarPatron] para saber cuál salió.
Future<Uint8List> renderizarPatronPng({
  required PatronTabla patron,
  required List<CoincidenciaPatron> coincidencias,
  required Map<String, Map<int, Map<String, String>>> indices,
  required FiltrosPatron filtros,
  required Color? Function(String) colorDe,
  required int sorteosBuscados,
  int vista = 1,
  int maximo = 20,
  double escala = 2.0,
}) async {
  final exportado = await exportarPatron(
    patron: patron,
    coincidencias: coincidencias,
    indices: indices,
    filtros: filtros,
    colorDe: colorDe,
    sorteosBuscados: sorteosBuscados,
    vista: vista,
    maximo: maximo,
    escala: escala,
  );
  return exportado.bytes;
}

/// Pinta una página (o la imagen entera) con su pie.
Future<ui.Image> _pintarPagina(
  List<_Bloque> bloques,
  double alto,
  double escala,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.scale(escala);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, _ancho, alto),
    Paint()..color = const Color(0xFFFFFFFF),
  );
  var y = 0.0;
  for (final bloque in bloques) {
    bloque.pintar(canvas, y);
    y += bloque.alto;
  }
  _pie(canvas, alto, await logoExportacion());
  final picture = recorder.endRecording();
  final imagen = await picture.toImage(
    (_ancho * escala).round(),
    (alto * escala).round(),
  );
  picture.dispose();
  return imagen;
}


/// Región de exportación para la rejilla semanal por turnos.
class _RegionTurnos {
  const _RegionTurnos(this.inicio, this.semanas, this.turnos);

  final DateTime inicio;
  final int semanas;
  final List<String> turnos;

  double get lado => ((_ancho - 2 * _margen - 2 * _padTarjeta - 26 -
          8 * (turnos.length - 1)) /
      (7 * turnos.length)).clamp(9.0, 22.0);

  double get alto => 18 + semanas * (lado * 0.95 + 3);
}

void _dibujarRegionTurnos(
  Canvas canvas,
  _RegionTurnos region, {
  required Map<int, Map<String, String>> indice,
  required Set<String> claves,
  required String? objetivo,
  required Set<String> entorno,
  required Color? Function(String) colorDe,
  required double x,
  required double y,
}) {
  final lado = region.lado;
  final alto = lado * 0.95;
  final anchoBloque = lado * 7;
  var cursorY = y;
  for (final turno in region.turnos) {
    _texto(
      canvas,
      nombreTurno(turno),
      Offset(x + 26 + region.turnos.indexOf(turno) * (anchoBloque + 8),
          cursorY),
      tamano: 8,
      color: _azul,
      negrita: true,
    );
  }
  cursorY += 12;
  for (var semana = 0; semana < region.semanas; semana++) {
    final domingo = sumarDias(region.inicio, semana * 7);
    _texto(
      canvas,
      nombreMes(domingo.month).substring(0, 3).toUpperCase(),
      Offset(x, cursorY + 3),
      tamano: 7,
      color: _gris,
      negrita: true,
    );
    for (var t = 0; t < region.turnos.length; t++) {
      final turno = region.turnos[t];
      for (var d = 0; d < 7; d++) {
        final fecha = sumarDias(domingo, d);
        final orden = ordenDeFecha(fecha);
        final clave = '$orden|$turno';
        final fijo = indice[orden]?[turno];
        final esPatron = claves.contains(clave);
        final esObjetivo = clave == objetivo;
        final esEntorno = entorno.contains(clave);
        final colorRegla = fijo == null ? null : colorDe(fijo);
        final rect = Rect.fromLTWH(
          x + 26 + t * (anchoBloque + 8) + d * lado,
          cursorY,
          lado,
          alto,
        );
        final fondo = esPatron
            ? (colorRegla ?? const Color(0xFFEFF6FF))
            : (esObjetivo
                ? _ambarClaro
                : (esEntorno ? const Color(0xFFDBEAFE) : Colors.white));
        canvas.drawRect(rect, Paint()..color = fondo);
        canvas.drawRect(
          rect.deflate(0.3),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = esObjetivo || esPatron ? 1.1 : 0.5
            ..color = esObjetivo
                ? const Color(0xFFF59E0B)
                : (esPatron ? _azul : _borde),
        );
        if (fijo != null && fijo.isNotEmpty) {
          final colorTexto = esPatron
              ? (ColorEngine.esClaro(fondo) ? _tinta : Colors.white)
              : (esObjetivo ? _ambar : (esEntorno ? const Color(0xFF1D4ED8) : _gris));
          final p = _pintor(
            fijo,
            tamano: lado < 13 ? 6.5 : 8,
            color: colorTexto,
            negrita: esPatron || esObjetivo || esEntorno,
          );
          p.paint(
            canvas,
            Offset(rect.center.dx - p.width / 2, rect.center.dy - p.height / 2),
          );
        }
      }
    }
    cursorY += alto + 3;
  }
}

// --- la rejilla de meses con turnos (Cubabingo) -----------------------------

/// Una columna de la región: un mes de un año con un turno.
typedef _Columna = (int, int, String);

/// La parte de la tabla de meses con turnos que hay que dibujar: los días del
/// mes en las filas y cada mes con sus turnos en las columnas, alrededor de la
/// figura con un margen.
class _Region {
  _Region(this.filas, this.columnas);

  final List<int> filas;
  final List<_Columna> columnas;

  double get ancho => _anchoDia + columnas.length * _anchoColumna;
  double get alto => _altoMes + _altoTurno + filas.length * _altoFila;
}

double get _anchoColumna =>
    ((_ancho - 2 * _margen - 2 * _padTarjeta - _anchoDia) / 10)
        .clamp(34.0, 54.0);

_Region _regionCubabingo({
  required String estado,
  required Set<String> claves,
  required String? objetivo,
  int margen = 2,
}) {
  final turnos = kTurnosPorState[estado] ?? const <String>['M'];
  int absoluta(int orden, String turno) {
    final anio = orden ~/ 10000;
    final mes = (orden ~/ 100) % 100;
    final indice = turnos.indexOf(turno);
    return (anio * 12 + mes - 1) * turnos.length + (indice < 0 ? 0 : indice);
  }

  final puntos = <(int, int)>[];
  for (final clave in <String>[...claves, if (objetivo != null) objetivo]) {
    final partes = clave.split('|');
    final orden = int.tryParse(partes.first);
    if (orden == null) continue;
    final turno = partes.length > 1 ? partes[1] : turnos.first;
    puntos.add((absoluta(orden, turno), orden % 100));
  }

  final filas = <int>[];
  final columnas = <_Columna>[];
  if (puntos.isEmpty) return _Region(filas, columnas);

  var colMin = puntos.first.$1;
  var colMax = colMin;
  var diaMin = puntos.first.$2;
  var diaMax = diaMin;
  for (final (columna, dia) in puntos) {
    if (columna < colMin) colMin = columna;
    if (columna > colMax) colMax = columna;
    if (dia < diaMin) diaMin = dia;
    if (dia > diaMax) diaMax = dia;
  }

  final desdeDia = (diaMin - margen).clamp(1, 31);
  final hastaDia = (diaMax + margen).clamp(1, 31);
  for (var dia = desdeDia; dia <= hastaDia; dia++) {
    filas.add(dia);
  }

  final ancho = turnos.length;
  for (var col = colMin - margen; col <= colMax + margen; col++) {
    final mesAbsoluto = (col - col % ancho) ~/ ancho;
    final anio = (mesAbsoluto - mesAbsoluto % 12) ~/ 12;
    columnas.add((anio, mesAbsoluto % 12 + 1, turnos[col % ancho]));
  }
  return _Region(filas, columnas);
}

/// Dibuja la región de la tabla y no devuelve nada: el alto ya se sabe.
void _dibujarRegion(
  Canvas canvas,
  _Region region, {
  required Map<int, Map<String, String>> indice,
  required Set<String> claves,
  required String? objetivo,
  required Color? Function(String) colorDe,
  required double x,
  required double y,
}) {
  final anchoCol = _anchoColumna;

  // Cabecera de meses: se agrupan de corrido, como en la pantalla.
  final grupos = <(int, int, int)>[];
  for (final (anio, mes, _) in region.columnas) {
    if (grupos.isNotEmpty &&
        grupos.last.$1 == anio &&
        grupos.last.$2 == mes) {
      grupos[grupos.length - 1] = (anio, mes, grupos.last.$3 + 1);
    } else {
      grupos.add((anio, mes, 1));
    }
  }
  var cursor = x + _anchoDia;
  for (final (_, mes, cuantas) in grupos) {
    final rect = Rect.fromLTWH(cursor, y, cuantas * anchoCol, _altoMes);
    canvas.drawRect(rect, Paint()..color = const Color(0xFF4472C4));
    final texto = _pintor(
      nombreMes(mes).substring(0, 3).toUpperCase(),
      tamano: 8,
      color: const Color(0xFFFFFFFF),
      negrita: true,
    );
    texto.paint(
      canvas,
      Offset(
        rect.center.dx - texto.width / 2,
        rect.center.dy - texto.height / 2,
      ),
    );
    cursor += cuantas * anchoCol;
  }

  // Cabecera de turnos.
  final yTurno = y + _altoMes;
  canvas.drawRect(
    Rect.fromLTWH(x, yTurno, _anchoDia, _altoTurno),
    Paint()..color = const Color(0xFF4472C4),
  );
  final diaTexto = _pintor(
    'Día',
    tamano: 7.5,
    color: const Color(0xFFFFFFFF),
    negrita: true,
  );
  diaTexto.paint(
    canvas,
    Offset(
      x + (_anchoDia - diaTexto.width) / 2,
      yTurno + (_altoTurno - diaTexto.height) / 2,
    ),
  );
  for (var i = 0; i < region.columnas.length; i++) {
    final rect = Rect.fromLTWH(
      x + _anchoDia + i * anchoCol,
      yTurno,
      anchoCol,
      _altoTurno,
    );
    canvas.drawRect(rect, Paint()..color = const Color(0xFF6085BF));
    final texto = _pintor(
      nombreTurno(region.columnas[i].$3),
      tamano: 7.5,
      color: const Color(0xFFFFFFFF),
      negrita: true,
    );
    texto.paint(
      canvas,
      Offset(
        rect.center.dx - texto.width / 2,
        rect.center.dy - texto.height / 2,
      ),
    );
  }

  // Filas de días.
  for (var f = 0; f < region.filas.length; f++) {
    final dia = region.filas[f];
    final filaY = y + _altoMes + _altoTurno + f * _altoFila;
    canvas.drawRect(
      Rect.fromLTWH(x, filaY, _anchoDia, _altoFila),
      Paint()..color = const Color(0xFFEEEEEE),
    );
    final etiqueta = _pintor(
      dia.toString().padLeft(2, '0'),
      tamano: 8.5,
      color: _tinta,
      negrita: true,
    );
    etiqueta.paint(
      canvas,
      Offset(
        x + (_anchoDia - etiqueta.width) / 2,
        filaY + (_altoFila - etiqueta.height) / 2,
      ),
    );

    for (var c = 0; c < region.columnas.length; c++) {
      final (anio, mes, turno) = region.columnas[c];
      final fecha = DateTime(anio, mes, dia);
      final existe = fecha.month == mes && fecha.day == dia;
      final orden = ordenDeFecha(fecha);
      final clave = '$orden|$turno';
      final fijo = existe ? (indice[orden]?[turno]) : null;
      final esPatron = existe && claves.contains(clave);
      final esObjetivo = existe && clave == objetivo;
      final colorRegla = fijo == null ? null : colorDe(fijo);
      final rect = Rect.fromLTWH(
        x + _anchoDia + c * anchoCol,
        filaY,
        anchoCol,
        _altoFila,
      );
      _casillaCubabingo(
        canvas,
        rect,
        fijo,
        esPatron: esPatron,
        esObjetivo: esObjetivo,
        colorRegla: colorRegla,
      );
    }
  }
}

void _casillaCubabingo(
  Canvas canvas,
  Rect rect,
  String? fijo, {
  required bool esPatron,
  required bool esObjetivo,
  required Color? colorRegla,
}) {
  final fondo = esPatron
      ? (colorRegla ?? const Color(0xFFEFF6FF))
      : (esObjetivo
          ? _ambarClaro
          : (fijo == null ? const Color(0xFFFFFFFF) : const Color(0xFFF8FAFC)));
  canvas.drawRect(rect, Paint()..color = fondo);

  final trazo = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = esObjetivo ? 1.4 : (esPatron ? 1.1 : 0.6)
    ..color = esObjetivo
        ? const Color(0xFFF59E0B)
        : (esPatron ? _azul : const Color(0xFFEDF2F7));
  canvas.drawRect(rect.deflate(0.35), trazo);

  if (fijo == null || fijo.isEmpty) return;
  final color = esPatron
      ? (ColorEngine.esClaro(fondo) ? const Color(0xFF111111) : Colors.white)
      : (esObjetivo ? _ambar : _gris);
  final pintor = _pintor(
    fijo,
    tamano: 9.5,
    color: color,
    negrita: esPatron || esObjetivo,
  );
  pintor.paint(
    canvas,
    Offset(
      rect.center.dx - pintor.width / 2,
      rect.center.dy - pintor.height / 2,
    ),
  );
}

/// Marco blanco con borde de la tarjeta, en coordenadas del bloque (y = 0).
void _tarjetaMarco(Canvas canvas, double alto) {
  final rect = Rect.fromLTWH(_margen, 0, _ancho - 2 * _margen, alto);
  final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(12));
  canvas.drawRRect(rrect, Paint()..color = const Color(0xFFFFFFFF));
  canvas.drawRRect(
    rrect,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _borde,
  );
}

/// Bloque de contenido con sus conteos (objetivos y entorno).
_Bloque _bloqueConteos({
  required String titulo,
  required String detalle,
  required List<ConteoPatron> conteos,
  int maximo = 10,
}) {
  final pintor = _Pintor();
  pintor.tarjetaConteos(
    titulo: titulo,
    detalle: detalle,
    conteos: conteos,
    maximo: maximo,
  );
  return _bloqueDe(pintor, hueco: 10);
}

// --- el PDF -----------------------------------------------------------------

// --- bloques ---------------------------------------------------------------

/// Un trozo de contenido que se puede dibujar en cualquier página: sabe lo
/// que ocupa y se pinta desde su borde de arriba. Una tarjeta nunca se parte.
class _Bloque {
  const _Bloque(this.alto, this.pintar);

  final double alto;
  final void Function(Canvas canvas, double y) pintar;
}

_Bloque _bloqueDe(_Pintor pintor, {double hueco = 0}) {
  final pasos = List<void Function(Canvas)>.of(pintor.pasos);
  return _Bloque(pintor.alto + hueco, (canvas, y) {
    canvas.save();
    canvas.translate(0, y);
    for (final paso in pasos) {
      paso(canvas);
    }
    canvas.restore();
  });
}

// --- dibujo de la tarjeta de conteos (pantalla/bloques) ---------------------

void _pie(Canvas canvas, double altoLienzo, ui.Image? logo) {
  final y = altoLienzo - _altoPie;
  canvas.drawLine(
    Offset(_margen, y),
    Offset(_ancho - _margen, y),
    Paint()
      ..color = _borde
      ..strokeWidth = 1,
  );

  final hoy = DateTime.now();
  final fecha = '${hoy.day.toString().padLeft(2, '0')}/'
      '${hoy.month.toString().padLeft(2, '0')}/${hoy.year}';
  _texto(
    canvas,
    'Generado el $fecha · VTablasPPL $kVersionApp',
    Offset(_margen, y + 18),
    tamano: 10,
    color: const Color(0xFF94A3B8),
  );

  if (logo == null) return;
  const altoLogo = 34.0;
  final anchoLogo = altoLogo * logo.width / logo.height;
  canvas.drawImageRect(
    logo,
    Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
    Rect.fromLTWH(
      _ancho - _margen - anchoLogo,
      y + 10,
      anchoLogo,
      altoLogo,
    ),
    Paint()
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true,
  );
}

// --- utilidades de texto ---------------------------------------------------

TextPainter _pintor(
  String texto, {
  required double tamano,
  required Color color,
  bool negrita = false,
  double? anchoMaximo,
}) {
  final pintor = TextPainter(
    text: TextSpan(
      text: texto,
      style: TextStyle(
        fontSize: tamano,
        color: color,
        fontWeight: negrita ? FontWeight.bold : FontWeight.normal,
        height: 1.25,
      ),
    ),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.left,
  )..layout(maxWidth: anchoMaximo ?? _ancho - 2 * _margen);
  return pintor;
}

void _texto(
  Canvas canvas,
  String texto,
  Offset posicion, {
  required double tamano,
  required Color color,
  bool negrita = false,
  double? anchoMaximo,
}) {
  _pintor(
    texto,
    tamano: tamano,
    color: color,
    negrita: negrita,
    anchoMaximo: anchoMaximo,
  ).paint(canvas, posicion);
}

void _textoDerecha(
  Canvas canvas,
  String texto,
  double derecha,
  double y, {
  required double tamano,
  required Color color,
  bool negrita = false,
  double? anchoMaximo,
}) {
  final pintor = _pintor(
    texto,
    tamano: tamano,
    color: color,
    negrita: negrita,
    anchoMaximo: anchoMaximo,
  );
  pintor.paint(canvas, Offset(derecha - pintor.width, y));
}

/// Va juntando los pasos de dibujo y lleva la cuenta del alto ocupado.
class _Pintor {
  _Pintor({double inicio = 0}) : y = inicio;

  final List<void Function(Canvas)> pasos = <void Function(Canvas)>[];
  double y;

  double get alto => y;

  void hueco(double cuanto) => y += cuanto;

  void texto(
    String texto, {
    required double tamano,
    Color color = _tinta,
    bool negrita = false,
  }) {
    final pintor = _pintor(
      texto,
      tamano: tamano,
      color: color,
      negrita: negrita,
    );
    final posicion = Offset(_margen, y);
    pasos.add((canvas) => pintor.paint(canvas, posicion));
    y += pintor.height + 2;
  }

  /// Recuadro de aviso en ámbar, con el texto partido en varias líneas.
  void aviso(String texto) {
    final pintor = _pintor(
      texto,
      tamano: 10.5,
      color: const Color(0xFF92400E),
      anchoMaximo: _ancho - 2 * _margen - 24,
    );
    final rect = Rect.fromLTWH(
      _margen,
      y,
      _ancho - 2 * _margen,
      pintor.height + 18,
    );
    final posicion = Offset(_margen + 12, y + 9);
    pasos.add((canvas) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()..color = const Color(0xFFFFFBEB),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFFFDE68A),
      );
      pintor.paint(canvas, posicion);
    });
    y = rect.bottom + 2;
  }

  /// Tarjeta con una lista de conteos: fijo, barra, veces y porcentaje.
  void tarjetaConteos({
    required String titulo,
    required String detalle,
    required List<ConteoPatron> conteos,
    int maximo = 10,
  }) {
    final filas =
        conteos.length > maximo ? conteos.sublist(0, maximo) : conteos;
    final alto = _padTarjeta * 2 + 16 + 14 + filas.length * 16;
    final rect = Rect.fromLTWH(_margen, y, _ancho - 2 * _margen, alto);
    pasos.add((canvas) {
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(12));
      canvas.drawRRect(rrect, Paint()..color = const Color(0xFFFFFFFF));
      _texto(
        canvas,
        titulo,
        Offset(rect.left + _padTarjeta, rect.top + _padTarjeta),
        tamano: 12,
        color: _tinta,
        negrita: true,
      );
      _texto(
        canvas,
        detalle,
        Offset(rect.left + _padTarjeta, rect.top + _padTarjeta + 16),
        tamano: 9.5,
        color: _gris,
      );

      var fila = rect.top + _padTarjeta + 32;
      for (var i = 0; i < filas.length; i++) {
        final conteo = filas[i];
        final destacado = i == 0;
        final color = destacado ? _azul : const Color(0xFF334155);

        final caja = Rect.fromLTWH(rect.left + _padTarjeta, fila, 32, 13);
        canvas.drawRRect(
          RRect.fromRectAndRadius(caja, const Radius.circular(3)),
          Paint()..color = destacado ? _azul : const Color(0xFFF1F5F9),
        );
        final etiqueta = _pintor(
          conteo.etiqueta,
          tamano: 9.5,
          color: destacado ? const Color(0xFFFFFFFF) : color,
          negrita: true,
        );
        etiqueta.paint(
          canvas,
          Offset(
            caja.center.dx - etiqueta.width / 2,
            caja.center.dy - etiqueta.height / 2,
          ),
        );

        final base = rect.left + _padTarjeta + 40;
        final anchoBarra =
            _ancho - 2 * _margen - _padTarjeta * 2 - 40 - 96;
        final barra = Rect.fromLTWH(base, fila + 4, anchoBarra, 5);
        canvas.drawRRect(
          RRect.fromRectAndRadius(barra, const Radius.circular(3)),
          Paint()..color = const Color(0xFFF1F5F9),
        );
        final parte = conteo.parte.clamp(0.0, 1.0);
        if (parte > 0) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(base, fila + 4, anchoBarra * parte, 5),
              const Radius.circular(3),
            ),
            Paint()..color = destacado ? _azul : const Color(0xFF93C5FD),
          );
        }

        _texto(
          canvas,
          'x${conteo.veces}',
          Offset(rect.right - _padTarjeta - 92, fila),
          tamano: 9.5,
          color: color,
          negrita: true,
        );
        _textoDerecha(
          canvas,
          conteo.porcentaje,
          rect.right - _padTarjeta,
          fila + 0.5,
          tamano: 9,
          color: _gris,
        );
        fila += 16;
      }
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = _borde,
      );
    });
    y = rect.bottom + 2;
  }
}
