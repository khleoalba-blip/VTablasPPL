import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/color_engine.dart';
import '../logic/patron_tabla.dart';
import 'imagen_tabla.dart' show logoExportacion;

/// Medidas de la imagen. Todo se dibuja en píxeles lógicos y el lienzo se
/// escala al final, así lo que se mide es lo que se pinta.
const double _ancho = 720;
const double _margen = 24;
const double _padTarjeta = 12;
const double _etiquetaMes = 44;
const double _huecoTurno = 10;
const double _altoCabeceraRejilla = 16;
const double _altoPie = 54;

const Color _tinta = Color(0xFF0F172A);
const Color _gris = Color(0xFF64748B);
const Color _azul = Color(0xFF0E63C4);
const Color _borde = Color(0xFFE2E8F0);
const Color _ambar = Color(0xFFB45309);
const Color _ambarClaro = Color(0xFFFFF7E6);

/// Dibuja la búsqueda de patrones como se ve en la ventana de resultados: el
/// dibujo arriba, con una semana por encima y otra por debajo, y una tarjeta
/// por aparición con todas sus casillas y lo que salió en el objetivo.
///
/// Nada se sale del lienzo: el ancho es fijo y cada rejilla se achica para
/// entrar, y los textos largos se parten en varias líneas.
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
  final pintor = _Pintor();
  final estado = nombreEstado(patron.estado);

  pintor.texto(
    'Patrón $estado · ${patron.cantidad} casillas',
    tamano: 20,
    negrita: true,
  );
  pintor.hueco(4);

  final ventana = ventanaDePatron(patron);
  final turnosTexto = patron.turnos.map(nombreTurno).join(', ');
  pintor.texto(
    'Dibujo original: ${formatearOrden(patron.origen.first.orden)} → '
    '${formatearOrden(patron.origen.last.orden)} · turnos $turnosTexto',
    tamano: 11,
    color: _gris,
  );

  final objetivo = patron.objetivo;
  if (objetivo != null) {
    final fijo = objetivo.fijo.isEmpty ? 'casilla vacía' : objetivo.fijo;
    pintor.texto(
      'Objetivo: $fijo · ${nombreTurno(objetivo.turno)} '
      '${formatearOrden(objetivo.orden)}',
      tamano: 11,
      color: _ambar,
      negrita: true,
    );
  }
  if (filtros.activo) {
    pintor.texto(
      'Filtros: ${filtros.etiquetas.join(' · ')}',
      tamano: 11,
      color: _azul,
      negrita: true,
    );
  }

  pintor.hueco(10);

  // El dibujo, dentro de su marco de semanas.
  final lado = _ladoPara(patron.turnos.length);
  final alto = lado * 0.92;
  final altoRejilla = _altoRejilla(ventana.$2, alto);
  final lineas = <String>[
    'Dibujo original: ${formatearOrden(patron.origen.first.orden)} → '
        '${formatearOrden(patron.origen.last.orden)} · turnos $turnosTexto',
  ];
  pintor.tarjeta(
    alto: _padTarjeta * 2 + 18 + altoRejilla + 6 + 14 * lineas.length,
    contenido: (canvas, x, y) {
      _texto(
        canvas,
        'Patrón dibujado',
        Offset(x + _padTarjeta, y + _padTarjeta),
        tamano: 12,
        color: _tinta,
        negrita: true,
      );
      _textoDerecha(
        canvas,
        '$estado · ${patron.cantidad} casillas',
        x + _ancho - _margen * 2 - _padTarjeta, // ancho interior menos padding
        y + _padTarjeta + 1,
        tamano: 10,
        color: _azul,
        negrita: true,
      );
      final altura = _rejilla(
        canvas,
        indice: indices[patron.estado] ?? const <int, Map<String, String>>{},
        semanas: ventana.$2,
        domingo: ventana.$1,
        turnos: patron.turnos,
        claves: <String>{
          for (final celda in patron.origen) '${celda.orden}|${celda.turno}',
        },
        objetivo: objetivo == null ? null : '${objetivo.orden}|${objetivo.turno}',
        colorDe: colorDe,
        x: x + _padTarjeta,
        y: y + _padTarjeta + 18,
      );
      var pie = y + _padTarjeta + 18 + altura + 6;
      for (final linea in lineas) {
        _texto(
          canvas,
          linea,
          Offset(x + _padTarjeta, pie),
          tamano: 9.5,
          color: _gris,
        );
        pie += 14;
      }
    },
  );

  pintor.hueco(14);

  // Arriba, lo que dicen todas las apariciones juntas: qué salió en la casilla
  // objetivo y qué fijos rodean al dibujo.
  final objetivos = objetivosDe(coincidencias);
  if (objetivos.isNotEmpty) {
    _tarjetaConteos(
      pintor,
      titulo: 'Objetivos',
      detalle: 'Lo que salió en la casilla objetivo, de más a menos repetido.',
      conteos: objetivos,
    );
    pintor.hueco(10);
  }

  final entorno = vista == 1
      ? entornoDe(
          patron: patron,
          coincidencias: coincidencias,
          indices: indices,
        )
      : EntornoPatron.nada;
  if (!entorno.vacio) {
    _tarjetaConteos(
      pintor,
      titulo: 'Entorno del dibujo',
      detalle: 'Los fijos de las ${entorno.casillas} casillas que rodean al '
          'dibujo, en las ${entorno.apariciones} apariciones.',
      conteos: entorno.conteos,
    );
    pintor.hueco(10);
  }

  // Cuántas apariciones y sobre qué se buscó.
  final visibles = coincidencias.length > maximo
      ? coincidencias.sublist(0, maximo)
      : coincidencias;
  pintor.texto(
    '${coincidencias.length} '
    '${coincidencias.length == 1 ? 'aparición' : 'apariciones'} · '
    '$sorteosBuscados sorteos de $estado',
    tamano: 12,
    negrita: true,
  );
  pintor.hueco(6);
  pintor.aviso(
    'Que el dibujo se repita es un hecho histórico: no cambia la probabilidad '
    'del próximo sorteo.',
  );
  pintor.hueco(12);

  for (final coincidencia in visibles) {
    final turnos = coincidencia.turnos;
    final ladoC = _ladoPara(turnos.length);
    final altoC = ladoC * 0.92;
    final ventanaC = ventanaDeCoincidencia(patron, coincidencia);
    final altoCaja = _altoRejilla(ventanaC.$2, altoC);
    final hayObjetivo = coincidencia.objetivoTurno != null;

    pintor.tarjeta(
      alto: _padTarjeta * 2 + 18 + altoCaja + (hayObjetivo ? 18 : 0),
      contenido: (canvas, x, y) {
        _texto(
          canvas,
          coincidencia.rango,
          Offset(x + _padTarjeta, y + _padTarjeta),
          tamano: 11,
          color: _tinta,
          negrita: true,
        );
        _textoDerecha(
          canvas,
          '${nombreEstado(coincidencia.estado)} · '
          '${nombreTurno(coincidencia.turno)}',
          x + _ancho - _margen * 2 - _padTarjeta,
          y + _padTarjeta + 1,
          tamano: 10,
          color: _azul,
          negrita: true,
        );
        _rejilla(
          canvas,
          indice: indices[coincidencia.estado] ??
              const <int, Map<String, String>>{},
          semanas: ventanaC.$2,
          domingo: ventanaC.$1,
          turnos: turnos,
          claves: coincidencia.claves,
          objetivo: hayObjetivo
              ? '${coincidencia.ordenObjetivo}|${coincidencia.objetivoTurno}'
              : null,
          colorDe: colorDe,
          x: x + _padTarjeta,
          y: y + _padTarjeta + 18,
        );
        if (hayObjetivo) {
          final fijo = coincidencia.objetivoFijo;
          final que = fijo == null || fijo.isEmpty ? 'vacío' : fijo;
          _texto(
            canvas,
            'Objetivo: $que · ${nombreTurno(coincidencia.objetivoTurno!)} '
            '${formatearOrden(coincidencia.ordenObjetivo ?? 0)}',
            Offset(
              x + _padTarjeta,
              y + _padTarjeta + 18 + altoCaja + 3,
            ),
            tamano: 10,
            color: _ambar,
            negrita: true,
          );
        }
      },
    );
    pintor.hueco(10);
  }

  if (coincidencias.length > maximo) {
    pintor.texto(
      'Se muestran las $maximo apariciones más recientes de '
      '${coincidencias.length}.',
      tamano: 10,
      color: _gris,
    );
    pintor.hueco(8);
  }

  final altoLienzo = pintor.alto + _altoPie + _margen;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.scale(escala);

  canvas.drawRect(
    Rect.fromLTWH(0, 0, _ancho, altoLienzo),
    Paint()..color = const Color(0xFFFFFFFF),
  );
  for (final paso in pintor.pasos) {
    paso(canvas);
  }

  _pie(canvas, altoLienzo, await logoExportacion());

  final picture = recorder.endRecording();
  final imagen = await picture.toImage(
    (_ancho * escala).round(),
    (altoLienzo * escala).round(),
  );
  final data = await imagen.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  imagen.dispose();
  if (data == null) {
    throw Exception('No se pudo generar la imagen del patrón.');
  }
  return data.buffer.asUint8List();
}

double _ladoPara(int turnos) {
  final disponible = _ancho - 2 * _margen - 2 * _padTarjeta;
  final huecos = _huecoTurno * (turnos - 1);
  return ((disponible - _etiquetaMes - huecos) / (7 * turnos)).clamp(16.0, 34.0);
}

double _altoRejilla(int semanas, double alto) =>
    _altoCabeceraRejilla + semanas * (alto + 2);

/// Dibuja la rejilla de semanas y devuelve lo que ocupa de alto.
double _rejilla(
  Canvas canvas, {
  required Map<int, Map<String, String>> indice,
  required DateTime domingo,
  required int semanas,
  required List<String> turnos,
  required Set<String> claves,
  required String? objetivo,
  required Color? Function(String) colorDe,
  required double x,
  required double y,
}) {
  final lado = _ladoPara(turnos.length);
  final alto = lado * 0.92;
  final fuente = lado >= 26 ? 10.0 : (lado >= 22 ? 9.0 : 8.0);
  final factor = 7 * lado;

  for (var t = 0; t < turnos.length; t++) {
    final centro = x +
        _etiquetaMes +
        t * (factor + _huecoTurno) +
        factor / 2;
    final pintor = _pintor(
      nombreTurno(turnos[t]),
      tamano: 9,
      color: _azul,
      negrita: true,
    );
    pintor.paint(
      canvas,
      Offset(centro - pintor.width / 2, y + 2),
    );
  }

  for (var semana = 0; semana < semanas; semana++) {
    final domingoFila = sumarDias(domingo, semana * 7);
    final filaY = y + _altoCabeceraRejilla + semana * (alto + 2);

    _texto(
      canvas,
      nombreMes(domingoFila.month).substring(0, 3).toUpperCase(),
      Offset(x, filaY + alto / 2 - 5),
      tamano: 7.5,
      color: _gris,
      negrita: true,
    );

    for (var t = 0; t < turnos.length; t++) {
      for (var d = 0; d < 7; d++) {
        final orden = ordenDeFecha(sumarDias(domingoFila, d));
        final clave = '$orden|${turnos[t]}';
        final fijo = indice[orden]?[turnos[t]];
        final rect = Rect.fromLTWH(
          x + _etiquetaMes + t * (factor + _huecoTurno) + d * lado,
          filaY,
          lado,
          alto,
        );
        _casilla(
          canvas,
          rect,
          fijo,
          esPatron: claves.contains(clave),
          esObjetivo: clave == objetivo,
          colorRegla: fijo == null ? null : colorDe(fijo),
          fuente: fuente,
        );
      }
    }
  }

  return _altoRejilla(semanas, alto);
}

void _casilla(
  Canvas canvas,
  Rect rect,
  String? fijo, {
  required bool esPatron,
  required bool esObjetivo,
  required Color? colorRegla,
  required double fuente,
}) {
  final fondo = esPatron
      ? (colorRegla ?? const Color(0xFFEFF6FF))
      : (esObjetivo ? _ambarClaro : const Color(0xFFFFFFFF));
  canvas.drawRect(rect, Paint()..color = fondo);

  final trazo = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = esObjetivo ? 1.4 : (esPatron ? 1.1 : 0.6)
    ..color = esObjetivo
        ? const Color(0xFFF59E0B)
        : (esPatron ? _azul : const Color(0xFFEDF2F7));
  canvas.drawRect(rect.deflate(0.5), trazo);

  if (fijo == null || fijo.isEmpty) return;

  final color = esPatron
      ? (ColorEngine.esClaro(fondo) ? const Color(0xFF111111) : Colors.white)
      : (esObjetivo ? _ambar : _gris);
  final pintor = _pintor(
    fijo,
    tamano: fuente,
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

/// Tarjeta con una lista de conteos: fijo, barra, veces y porcentaje.
///
/// Se usa para los objetivos y para el entorno del dibujo, tanto en la pantalla
/// como en la imagen exportada.
void _tarjetaConteos(
  _Pintor pintor, {
  required String titulo,
  required String detalle,
  required List<ConteoPatron> conteos,
  int maximo = 10,
}) {
  final filas = conteos.length > maximo ? conteos.sublist(0, maximo) : conteos;
  final alto = _padTarjeta * 2 + 16 + 14 + filas.length * 16;
  pintor.tarjeta(
    alto: alto,
    contenido: (canvas, x, y) {
      _texto(
        canvas,
        titulo,
        Offset(x + _padTarjeta, y + _padTarjeta),
        tamano: 12,
        color: _tinta,
        negrita: true,
      );
      _texto(
        canvas,
        detalle,
        Offset(x + _padTarjeta, y + _padTarjeta + 16),
        tamano: 9.5,
        color: _gris,
      );

      var fila = y + _padTarjeta + 32;
      for (var i = 0; i < filas.length; i++) {
        final conteo = filas[i];
        final destacado = i == 0;
        final color = destacado ? _azul : const Color(0xFF334155);

        final caja = Rect.fromLTWH(x + _padTarjeta, fila, 32, 13);
        canvas.drawRRect(
          RRect.fromRectAndRadius(caja, const Radius.circular(3)),
          Paint()
            ..color = destacado ? _azul : const Color(0xFFF1F5F9),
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

        final base = x + _padTarjeta + 40;
        final anchoBarra = _ancho - 2 * _margen - _padTarjeta * 2 - 40 - 96;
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
          Offset(x + _ancho - _margen * 2 - _padTarjeta - 92, fila),
          tamano: 9.5,
          color: color,
          negrita: true,
        );
        _textoDerecha(
          canvas,
          conteo.porcentaje,
          x + _ancho - _margen * 2 - _padTarjeta,
          fila + 0.5,
          tamano: 9,
          color: _gris,
        );
        fila += 16;
      }
    },
  );
}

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
  final List<void Function(Canvas)> pasos = <void Function(Canvas)>[];
  double y = _margen;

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

  /// Tarjeta blanca con borde; el contenido se dibuja en coordenadas
  /// absolutas del lienzo.
  void tarjeta({
    required double alto,
    required void Function(Canvas canvas, double x, double y) contenido,
  }) {
    final rect = Rect.fromLTWH(
      _margen,
      y,
      _ancho - 2 * _margen,
      alto,
    );
    pasos.add((canvas) {
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(12));
      canvas.drawRRect(rrect, Paint()..color = const Color(0xFFFFFFFF));
      contenido(canvas, rect.left, rect.top);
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
