import 'dart:ui' show Color;

import '../core/constants.dart';
import '../models/sorteo.dart';
import 'color_engine.dart';
import 'tabla_model.dart';

const Color _azulOscuro = Color(0xFF2F5597);
const Color _azul = Color(0xFF4472C4);
const Color _azulClaro = Color(0xFF6085BF);
const Color _gris = Color(0xFFEEEEEE);

String _clave(DateTime fecha) =>
    '${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-'
    '${fecha.day.toString().padLeft(2, '0')}';

/// Tabla clásica: días en filas, meses (con sus turnos) en columnas.
TablaExportable construirCubabingo({
  required String estado,
  required int anio,
  required List<int> meses,
  required List<Sorteo> sorteos,
  required Color? Function(String) colorDe,
}) {
  final turnos = kTurnosPorState[estado] ?? const <String>['M'];

  final celdas = <String, String>{};
  for (final sorteo in sorteos) {
    final fecha = sorteo.fecha;
    if (fecha == null || sorteo.fijos.isEmpty) continue;
    celdas['${fecha.day}-${fecha.month}-${sorteo.draw}'] = sorteo.fijos.first;
  }

  final anchos = <double>[40, ...List<double>.filled(meses.length * turnos.length, 48)];

  final filas = <List<CeldaTabla>>[];

  filas.add(<CeldaTabla>[
    const CeldaTabla(texto: 'Día', fondo: _azulOscuro, colorTexto: Color(0xFFFFFFFF), negrita: true),
    for (final mes in meses)
      CeldaTabla(
        texto: nombreMes(mes).toUpperCase(),
        fondo: _azul,
        colorTexto: const Color(0xFFFFFFFF),
        span: turnos.length,
        negrita: true,
      ),
  ]);

  filas.add(<CeldaTabla>[
    const CeldaTabla(texto: 'T', fondo: _azulClaro, colorTexto: Color(0xFFFFFFFF), negrita: true),
    for (final _ in meses)
      for (final turno in turnos)
        CeldaTabla(texto: turno, fondo: _azulClaro, colorTexto: const Color(0xFFFFFFFF), negrita: true),
  ]);

  for (var dia = 1; dia <= 31; dia++) {
    final fila = <CeldaTabla>[
      CeldaTabla(texto: '$dia', fondo: _gris, negrita: true),
    ];
    for (final mes in meses) {
      for (final turno in turnos) {
        final fijo = celdas['$dia-$mes-$turno'];
        final color = fijo == null ? null : colorDe(fijo);
        fila.add(
          CeldaTabla(
            texto: fijo ?? '',
            fondo: color,
            colorTexto: color == null
                ? null
                : (ColorEngine.esClaro(color)
                    ? const Color(0xFF111111)
                    : const Color(0xFFFFFFFF)),
          ),
        );
      }
    }
    filas.add(fila);
  }

  return TablaExportable(
    titulo: '$estado $anio',
    anchos: anchos,
    altoFila: 34,
    filas: filas,
    fondoTitulo: const Color(0xFFFFFFFF),
    colorTitulo: _azulOscuro,
  );
}

/// Vista "Rolan Sensei": una columna por turno, organizada por semanas.
TablaExportable construirSensei({
  required String estado,
  required int anio,
  required List<int> meses,
  required List<Sorteo> sorteos,
  required Color? Function(String) colorDe,
}) {
  final turnos = kTurnosPorState[estado] ?? const <String>['M'];

  final porFecha = <String, Map<String, String>>{};
  for (final sorteo in sorteos) {
    final fecha = sorteo.fecha;
    if (fecha == null || sorteo.fijos.isEmpty) continue;
    final mapa = porFecha.putIfAbsent(_clave(fecha), () => <String, String>{});
    mapa[sorteo.draw] = sorteo.fijos.first;
  }

  final semanas = <DateTime>[];
  DateTime? previa;
  for (final mes in meses) {
    final primero = DateTime(anio, mes, 1);
    final ultimo = DateTime(anio, mes + 1, 0);
    var inicio = primero.subtract(Duration(days: primero.weekday % 7));
    while (!inicio.isAfter(ultimo)) {
      if (previa == null || !inicio.isAtSameMomentAs(previa)) {
        semanas.add(inicio);
        previa = inicio;
      }
      inicio = inicio.add(const Duration(days: 7));
    }
  }

  const anchoSem = 34.0;
  const anchoMes = 44.0;
  const anchoDia = 36.0;
  const espacio = 14.0;

  final anchos = <double>[];
  for (var i = 0; i < turnos.length; i++) {
    if (i > 0) anchos.add(espacio);
    anchos
      ..add(anchoSem)
      ..add(anchoMes)
      ..addAll(List<double>.filled(7, anchoDia));
  }

  final filas = <List<CeldaTabla>>[];

  filas.add(<CeldaTabla>[
    for (var i = 0; i < turnos.length; i++) ...<CeldaTabla>[
      if (i > 0) const CeldaTabla(borde: false),
      CeldaTabla(
        texto: '$estado $anio · ${turnos[i]}',
        span: 9,
        borde: false,
        negrita: true,
        colorTexto: _azulOscuro,
      ),
    ],
  ]);

  filas.add(<CeldaTabla>[
    for (var i = 0; i < turnos.length; i++) ...<CeldaTabla>[
      if (i > 0) const CeldaTabla(borde: false),
      const CeldaTabla(texto: 'Sem', fondo: _azul, colorTexto: Color(0xFFFFFFFF), negrita: true),
      const CeldaTabla(texto: 'Mes', fondo: _azul, colorTexto: Color(0xFFFFFFFF), negrita: true),
      for (final dia in kDiasSemanaCorto)
        CeldaTabla(texto: dia, fondo: _azul, colorTexto: const Color(0xFFFFFFFF), negrita: true),
    ],
  ]);

  for (var indice = 0; indice < semanas.length; indice++) {
    final inicio = semanas[indice];
    final fila = <CeldaTabla>[];

    String? etiquetaMes;
    for (var d = 0; d < 7; d++) {
      final dia = inicio.add(Duration(days: d));
      if (meses.contains(dia.month) && dia.day == 1) {
        etiquetaMes = nombreMes(dia.month).substring(0, 3).toUpperCase();
        break;
      }
    }

    for (var i = 0; i < turnos.length; i++) {
      if (i > 0) fila.add(const CeldaTabla(borde: false));
      fila.add(CeldaTabla(texto: '${indice + 1}', fondo: _gris, negrita: true));
      fila.add(
        CeldaTabla(
          texto: etiquetaMes ?? '',
          colorTexto: const Color(0xFF0000CC),
          negrita: true,
        ),
      );

      for (var d = 0; d < 7; d++) {
        final dia = inicio.add(Duration(days: d));
        final enRango = meses.contains(dia.month);
        final delDia = porFecha[_clave(dia)];
        final String? fijo =
            enRango && delDia != null ? delDia[turnos[i]] : null;
        if (fijo == null) {
          fila.add(CeldaTabla(texto: enRango && dia.day == 1 ? '${dia.day}°' : ''));
          continue;
        }
        final color = colorDe(fijo);
        fila.add(
          CeldaTabla(
            texto: dia.day == 1 ? '$fijo°' : fijo,
            fondo: color,
            colorTexto: color == null
                ? null
                : (ColorEngine.esClaro(color)
                    ? const Color(0xFF111111)
                    : const Color(0xFFFFFFFF)),
          ),
        );
      }
    }
    filas.add(fila);
  }

  return TablaExportable(
    titulo: '$estado $anio · vista por turnos',
    anchos: anchos,
    altoFila: 32,
    filas: filas,
    fondoTitulo: const Color(0xFFFFFFFF),
    colorTitulo: _azulOscuro,
  );
}
