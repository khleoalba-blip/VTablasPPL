import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../logic/color_engine.dart';
import '../logic/tabla_model.dart';
import 'pdf_imagenes.dart';

const double _margen = 18;
const double _altoTitulo = 42;
const double _altoPie = 96;
const double _altoLogo = 58;
const double _trazo = 0.8;

ui.Image? _logoCache;

/// Carga (una sola vez) el logo que se usa como marca de agua del pie.
Future<ui.Image?> _cargarLogo() async {
  final cache = _logoCache;
  if (cache != null) return cache;
  try {
    final datos = await rootBundle.load('assets/icon/marca_agua.png');
    final codec = await ui.instantiateImageCodec(
      datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes),
    );
    final frame = await codec.getNextFrame();
    _logoCache = frame.image;
    return frame.image;
  } catch (_) {
    return null;
  }
}

/// El logo del pie, para que otras imágenes usen la misma marca.
Future<ui.Image?> logoExportacion() => _cargarLogo();

/// Genera el PNG de una tabla.
///
/// Todo se dibuja en píxeles de dispositivo (se multiplica por [escala] en
/// lugar de usar `canvas.scale`), para que el tamaño del lienzo y el de la
/// imagen coincidan siempre. No se usan clips por celda: el texto se ajusta
/// con `TextPainter` y `ellipsis`.
///
/// Al pie se dibuja la marca de agua, fuera del área de la tabla para no
/// tapar ningún dato.
Future<Uint8List> renderizarTablaPng(
  TablaExportable tabla, {
  double escala = 2.0,
}) async {
  final anchoLogico = tabla.anchoTotal + _margen * 2;
  final altoTabla =
      _margen + _altoTitulo + tabla.altoFila * tabla.filas.length;
  final altoLogico = altoTabla + _altoPie;

  final ancho = (anchoLogico * escala).round();
  final alto = (altoLogico * escala).round();

  double px(double valorLogico) => valorLogico * escala;

  final logo = await _cargarLogo();

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  canvas.drawRect(
    Rect.fromLTWH(0, 0, ancho.toDouble(), alto.toDouble()),
    Paint()..color = const Color(0xFFFFFFFF),
  );

  _texto(
    canvas,
    tabla.titulo,
    Offset(px(anchoLogico / 2), px(_margen + _altoTitulo / 2)),
    tamano: px(18),
    color: tabla.colorTitulo ?? const Color(0xFF1A1A1A),
    negrita: true,
  );

  var y = _margen + _altoTitulo;
  for (final fila in tabla.filas) {
    var x = _margen;
    var columna = 0;
    for (final celda in fila) {
      var anchoCelda = 0.0;
      for (var k = 0; k < celda.span; k++) {
        if (columna + k < tabla.anchos.length) {
          anchoCelda += tabla.anchos[columna + k];
        }
      }

      final rect = Rect.fromLTWH(
        px(x),
        px(y),
        px(anchoCelda),
        px(tabla.altoFila),
      );
      final fondo = celda.fondo ?? const Color(0xFFFFFFFF);

      canvas.drawRect(rect, Paint()..color = fondo);
      if (celda.borde) {
        canvas.drawRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = _trazo * escala
            ..color = const Color(0xFF2B2B2B),
        );
      }

      if (celda.texto.isNotEmpty) {
        final color = celda.colorTexto ??
            (ColorEngine.esClaro(fondo)
                ? const Color(0xFF111111)
                : const Color(0xFFFFFFFF));
        _texto(
          canvas,
          celda.texto,
          rect.center,
          tamano: px(11.5),
          color: color,
          negrita: celda.negrita,
          anchoMaximo: rect.width - px(2),
        );
      }

      x += anchoCelda;
      columna += celda.span;
    }
    y += tabla.altoFila;
  }

  _dibujarPie(
    canvas: canvas,
    logo: logo,
    anchoLogico: anchoLogico,
    altoTabla: altoTabla,
    px: px,
    escala: escala,
  );

  final picture = recorder.endRecording();
  final imagen = await picture.toImage(ancho, alto);
  final data = await imagen.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  imagen.dispose();

  if (data == null) {
    throw Exception('No se pudo generar la imagen de la tabla.');
  }
  return data.buffer.asUint8List();
}

/// Pie de imagen: línea separadora, fecha de generación y logo a la derecha.
void _dibujarPie({
  required Canvas canvas,
  required ui.Image? logo,
  required double anchoLogico,
  required double altoTabla,
  required double Function(double) px,
  required double escala,
}) {
  final yLinea = altoTabla + 6;

  canvas.drawLine(
    Offset(px(_margen), px(yLinea)),
    Offset(px(anchoLogico - _margen), px(yLinea)),
    Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1 * escala,
  );

  final centroPie = yLinea + (_altoPie - 6) / 2;

  final hoy = DateTime.now();
  final fecha = '${hoy.day.toString().padLeft(2, '0')}/'
      '${hoy.month.toString().padLeft(2, '0')}/${hoy.year}';
  _texto(
    canvas,
    'Generado el $fecha',
    Offset(px(_margen), px(centroPie)),
    tamano: px(10),
    color: const Color(0xFF94A3B8),
    izquierda: true,
  );

  if (logo == null) return;

  final altoLogo = _altoLogo;
  final anchoLogo = altoLogo * logo.width / logo.height;
  final x = anchoLogico - _margen - anchoLogo;
  final y = centroPie - altoLogo / 2;

  canvas.drawImageRect(
    logo,
    Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
    Rect.fromLTWH(px(x), px(y), px(anchoLogo), px(altoLogo)),
    Paint()
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true,
  );
}

void _texto(
  Canvas canvas,
  String texto,
  Offset ancla, {
  required double tamano,
  required Color color,
  bool negrita = false,
  double? anchoMaximo,
  bool izquierda = false,
}) {
  final pintor = TextPainter(
    text: TextSpan(
      text: texto,
      style: TextStyle(
        fontSize: tamano,
        color: color,
        fontWeight: negrita ? FontWeight.bold : FontWeight.normal,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: anchoMaximo ?? double.infinity);

  final desplazamiento = izquierda
      ? Offset(0, -pintor.height / 2)
      : Offset(-pintor.width / 2, -pintor.height / 2);
  pintor.paint(canvas, ancla + desplazamiento);
}

/// Lo que se exportó de la tabla: la imagen o, si es demasiado alta, el PDF.
class TablaExportada {
  const TablaExportada({
    required this.bytes,
    required this.pdf,
    this.paginas = 1,
  });

  final Uint8List bytes;
  final bool pdf;
  final int paginas;

  String get extension => pdf ? 'pdf' : 'png';
}

/// Alto lógico a partir del cual la tabla ya no entra cómoda en una imagen.
const double _altoMaxPng = 1800;

/// Alto lógico que puede ocupar cada página del PDF (título, filas y pie).
const double _altoPagina = 1300;

/// Exporta la tabla: PNG si entra en una imagen; si es demasiado alta, un PDF
/// de varias páginas con la cabecera repetida arriba y ninguna fila cortada.
Future<TablaExportada> exportarTabla(
  TablaExportable tabla, {
  double escala = 2.0,
}) async {
  final altoLogico =
      _margen + _altoTitulo + tabla.altoFila * tabla.filas.length + _altoPie;
  if (altoLogico <= _altoMaxPng) {
    return TablaExportada(
      bytes: await renderizarTablaPng(tabla, escala: escala),
      pdf: false,
    );
  }

  // Las dos primeras filas son la cabecera (meses y turnos, o el título de
  // cada bloque y los días): se repiten en todas las páginas.
  final cabecera = tabla.filas.length < 2 ? tabla.filas.length : 2;
  final encabezado = tabla.filas.sublist(0, cabecera);
  final cuerpo = tabla.filas.sublist(cabecera);

  final porPagina = ((_altoPagina - _margen - _altoTitulo - _altoPie) /
          tabla.altoFila)
      .floor() - cabecera;

  final logo = await _cargarLogo();
  final anchoLogico = tabla.anchoTotal + _margen * 2;
  final hojas = <HojaRgb>[];

  for (var desde = 0; desde < cuerpo.length; desde += porPagina) {
    final hasta = (desde + porPagina).clamp(0, cuerpo.length);
    final filas = <List<CeldaTabla>>[
      ...encabezado,
      ...cuerpo.sublist(desde, hasta),
    ];
    final altoPagina = _margen +
        _altoTitulo +
        tabla.altoFila * filas.length +
        _altoPie;
    final ancho = (anchoLogico * escala).round();
    final alto = (altoPagina * escala).round();
    double px(double v) => v * escala;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, ancho.toDouble(), alto.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    _dibujarTablaEn(
      canvas,
      tabla,
      filas: filas,
      escala: escala,
      logo: logo,
      px: px,
    );

    final picture = recorder.endRecording();
    final imagen = await picture.toImage(ancho, alto);
    final data = await imagen.toByteData(format: ui.ImageByteFormat.rawRgba);
    picture.dispose();
    imagen.dispose();
    if (data == null) {
      throw Exception('No se pudo generar la página de la tabla.');
    }
    hojas.add(
      HojaRgb(
        ancho: ancho,
        alto: alto,
        rgb: comprimirRgb(data.buffer.asUint8List()),
      ),
    );
  }

  return TablaExportada(
    bytes: pdfDeHojas(hojas),
    pdf: true,
    paginas: hojas.length,
  );
}

/// Dibuja el título, las filas y el pie de una página de la tabla.
void _dibujarTablaEn(
  Canvas canvas,
  TablaExportable tabla, {
  required List<List<CeldaTabla>> filas,
  required double escala,
  required ui.Image? logo,
  required double Function(double) px,
}) {
  final anchoLogico = tabla.anchoTotal + _margen * 2;
  _texto(
    canvas,
    tabla.titulo,
    Offset(px(anchoLogico / 2), px(_margen + _altoTitulo / 2)),
    tamano: px(18),
    color: tabla.colorTitulo ?? const Color(0xFF1A1A1A),
    negrita: true,
  );

  var y = _margen + _altoTitulo;
  for (final fila in filas) {
    var x = _margen;
    var columna = 0;
    for (final celda in fila) {
      var anchoCelda = 0.0;
      for (var k = 0; k < celda.span; k++) {
        if (columna + k < tabla.anchos.length) {
          anchoCelda += tabla.anchos[columna + k];
        }
      }
      final rect = Rect.fromLTWH(
        px(x),
        px(y),
        px(anchoCelda),
        px(tabla.altoFila),
      );
      final fondo = celda.fondo ?? const Color(0xFFFFFFFF);

      canvas.drawRect(rect, Paint()..color = fondo);
      if (celda.borde) {
        canvas.drawRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = _trazo * escala
            ..color = const Color(0xFF2B2B2B),
        );
      }
      if (celda.texto.isNotEmpty) {
        final color = celda.colorTexto ??
            (ColorEngine.esClaro(fondo)
                ? const Color(0xFF111111)
                : const Color(0xFFFFFFFF));
        _texto(
          canvas,
          celda.texto,
          rect.center,
          tamano: px(11.5),
          color: color,
          negrita: celda.negrita,
          anchoMaximo: rect.width - px(2),
        );
      }
      x += anchoCelda;
      columna += celda.span;
    }
    y += tabla.altoFila;
  }

  _dibujarPie(
    canvas: canvas,
    logo: logo,
    anchoLogico: anchoLogico,
    altoTabla: y,
    px: px,
    escala: escala,
  );
}
