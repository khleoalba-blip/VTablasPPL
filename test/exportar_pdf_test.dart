// La exportación: PNG cuando entra en una imagen y PDF cuando es muy alta.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/export/imagen_tabla.dart';
import 'package:vtablasppl/export/patron_imagen.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/logic/tabla_builders.dart';
import 'package:vtablasppl/models/sorteo.dart';

List<Sorteo> _anio(int anio, String estado) {
  final turnos = kTurnosPorState[estado] ?? const <String>['M'];
  final salida = <Sorteo>[];
  final inicio = DateTime(anio, 1, 1);
  for (var d = 0; d < 365; d++) {
    final fecha = DateTime(inicio.year, inicio.month, inicio.day + d);
    for (final turno in turnos) {
      final n1 = (d + turno.codeUnitAt(0)) % 10;
      final n2 = (d * 3) % 10;
      final n3 = (d + 5) % 10;
      salida.add(
        Sorteo(
          date: '${fecha.day.toString().padLeft(2, '0')}/'
              '${fecha.month.toString().padLeft(2, '0')}/'
              '${(anio % 100).toString().padLeft(2, '0')}',
          state: estado,
          draw: turno,
          numbers: '$n1-$n2-$n3',
          fijos: <String>['$n2$n3'],
        ),
      );
    }
  }
  return salida;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('la tabla por turnos demasiado alta sale en PDF, sin cortar filas',
      () async {
    final tabla = construirSensei(
      estado: 'GA',
      anio: 2026,
      meses: List<int>.generate(12, (i) => i + 1),
      sorteos: _anio(2026, 'GA'),
      colorDe: (_) => null,
    );
    final exportada = await exportarTabla(tabla);
    expect(exportada.pdf, isTrue);
    expect(exportada.extension, 'pdf');
    expect(exportada.paginas, greaterThan(1));
    final texto = String.fromCharCodes(exportada.bytes);
    expect(texto.startsWith('%PDF-'), isTrue);
    expect(texto.contains('startxref'), isTrue);
    expect(texto.contains('%%EOF'), isTrue);
    // Una página por hoja y una imagen por página.
    expect(texto.contains('/Count ${exportada.paginas}'), isTrue);
    expect(
      RegExp('/Subtype /Image').allMatches(texto).length,
      exportada.paginas,
    );
  });

  test('la tabla que entra en una imagen sigue saliendo como PNG', () async {
    final tabla = construirCubabingo(
      estado: 'FL',
      anio: 2026,
      meses: const <int>[1],
      sorteos: _anio(2026, 'FL'),
      colorDe: (_) => null,
    );
    final exportada = await exportarTabla(tabla);
    expect(exportada.pdf, isFalse);
    expect(exportada.extension, 'png');
    expect(exportada.bytes.sublist(0, 4), <int>[0x89, 0x50, 0x4E, 0x47]);
  });

  test('el patrón muy alto también sale en PDF con la rejilla de meses',
      () async {
    final datos = _anio(2026, 'GA');
    final indices = indicesDe(datos);
    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        const CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        const CeldaOrigen(orden: 20260125, turno: 'E', fijo: '92'),
      ],
    )!;
    final coincidencias = <CoincidenciaPatron>[
      for (var i = 0; i < 6; i++)
        CoincidenciaPatron(
          estado: 'GA',
          turno: 'M',
          ordenAncla: 20260105 + i,
          ordenHasta: 20260125 + i,
          turnos: const <String>['M', 'E'],
          claves: <String>{
            '${20260105 + i}|M',
            '${20260125 + i}|E',
          },
        ),
    ];
    final exportado = await exportarPatron(
      patron: patron,
      coincidencias: coincidencias,
      indices: indices,
      filtros: FiltrosPatron.nada,
      colorDe: (_) => null,
      sorteosBuscados: datos.length,
    );
    expect(exportado.pdf, isTrue);
    expect(exportado.paginas, greaterThan(1));
    expect(String.fromCharCodes(exportado.bytes.take(5)), '%PDF-');
    expect(String.fromCharCodes(exportado.bytes).contains('%%EOF'), isTrue);

    // El mismo patrón con dos apariciones entra en una imagen.
    final corto = await exportarPatron(
      patron: patron,
      coincidencias: coincidencias.sublist(0, 1),
      indices: indices,
      filtros: FiltrosPatron.nada,
      colorDe: (_) => null,
      sorteosBuscados: datos.length,
    );
    expect(corto.pdf, isFalse);
    final imagen = await ui.instantiateImageCodec(corto.bytes);
    final frame = await imagen.getNextFrame();
    expect(frame.image.width, 1440);
    frame.image.dispose();
  });
}
