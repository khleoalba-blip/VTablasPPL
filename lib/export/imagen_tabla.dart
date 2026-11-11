import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../logic/color_engine.dart';
import '../logic/tabla_model.dart';

/// Genera el PNG de una tabla. Se dibuja a 2x para que se vea nítido al
/// compartirlo o abrirlo en el móvil.
Future<Uint8List> renderizarTablaPng(
  TablaExportable tabla, {
  double escala = 2.0,
}) async {
  const double margen = 18;
  const double altoTitulo = 42;

  final ancho = tabla.anchoTotal + margen * 2;
  final alto =
      margen * 2 + altoTitulo + tabla.altoFila * tabla.filas.length + 6;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, ancho, alto));
  canvas.scale(escala, escala);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, ancho, alto),
    Paint()..color = const Color(0xFFFFFFFF),
  );

  _texto(
    canvas,
    tabla.titulo,
    Offset(ancho / 2, margen + altoTitulo / 2),
    tamano: 18,
    color: tabla.colorTitulo ?? const Color(0xFF1A1A1A),
    negrita: true,
  );

  var y = margen + altoTitulo;
  for (final fila in tabla.filas) {
    var x = margen;
    var columna = 0;
    for (final celda in fila) {
      var anchoCelda = 0.0;
      for (var k = 0; k < celda.span; k++) {
        if (columna + k < tabla.anchos.length) {
          anchoCelda += tabla.anchos[columna + k];
        }
      }
      final rect = Rect.fromLTWH(x, y, anchoCelda, tabla.altoFila);
      final fondo = celda.fondo ?? const Color(0xFFFFFFFF);
      canvas.drawRect(rect, Paint()..color = fondo);
      if (celda.borde) {
        canvas.drawRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = const Color(0xFF2B2B2B),
        );
      }
      if (celda.texto.isNotEmpty) {
        final color = celda.colorTexto ??
            (ColorEngine.esClaro(fondo)
                ? const Color(0xFF111111)
                : const Color(0xFFFFFFFF));
        canvas.save();
        canvas.clipRect(rect);
        _texto(
          canvas,
          celda.texto,
          rect.center,
          tamano: 11.5,
          color: color,
          negrita: celda.negrita,
        );
        canvas.restore();
      }
      x += anchoCelda;
      columna += celda.span;
    }
    y += tabla.altoFila;
  }

  final picture = recorder.endRecording();
  final imagen = await picture.toImage(
    (ancho * escala).round(),
    (alto * escala).round(),
  );
  final data = await imagen.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  imagen.dispose();

  if (data == null) {
    throw Exception('No se pudo generar la imagen de la tabla.');
  }
  return data.buffer.asUint8List();
}

void _texto(
  Canvas canvas,
  String texto,
  Offset centro, {
  required double tamano,
  required Color color,
  bool negrita = false,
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
  )..layout();
  pintor.paint(canvas, centro - Offset(pintor.width / 2, pintor.height / 2));
}
