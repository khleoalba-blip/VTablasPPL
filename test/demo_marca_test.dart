import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/export/imagen_tabla.dart';
import 'package:vtablasppl/logic/tabla_builders.dart';
import 'package:vtablasppl/models/sorteo.dart';

List<Sorteo> _datos(int meses) {
  final salida = <Sorteo>[];
  for (var mes = 1; mes <= meses; mes++) {
    for (var dia = 1; dia <= 28; dia++) {
      for (final turno in kTurnosPorState['GA']!) {
        salida.add(
          Sorteo(
            date: '${dia.toString().padLeft(2, '0')}/'
                '${mes.toString().padLeft(2, '0')}/26',
            state: 'GA',
            draw: turno,
            numbers: '1-2-3',
            fijos: const <String>['23', '32'],
          ),
        );
      }
    }
  }
  return salida;
}

void main() {
  testWidgets('la marca de agua se dibuja al pie del PNG', (tester) async {
    final tabla = construirSensei(
      estado: 'GA',
      anio: 2026,
      meses: const <int>[1, 2, 3],
      sorteos: _datos(3),
      colorDe: (fijo) => fijo == '23' ? const Color(0xFFFF0000) : null,
    );

    final bytes = await tester.runAsync(() => renderizarTablaPng(tabla));
    expect(bytes, isNotNull);

    // Se guarda una copia para revisión manual (build/ está fuera del repo).
    File('build/demo_marca.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);

    final resultado = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final imagen = frame.image;
      final datos = await imagen.toByteData(format: ui.ImageByteFormat.rawRgba);
      final ancho = imagen.width;
      final alto = imagen.height;
      final pixeles = datos!.buffer.asUint8List();

      bool blanco(int x, int y) {
        final offset = (y * ancho + x) * 4;
        return pixeles[offset] > 245 &&
            pixeles[offset + 1] > 245 &&
            pixeles[offset + 2] > 245;
      }

      var enPie = 0;
      for (var y = alto - 190; y < alto; y += 2) {
        for (var x = ancho - 380; x < ancho; x += 2) {
          if (!blanco(x, y)) enPie++;
        }
      }

      // El pie debe ocupar al menos 90 px lógicos (180 de dispositivo).
      final altoTabla = 18 + 42 + 32 * tabla.filas.length;
      return <String, int>{
        'ancho': ancho,
        'alto': alto,
        'altoEsperado': ((altoTabla + 96) * 2).round(),
        'enPie': enPie,
      };
    });

    debugPrint(
      'PNG ${resultado!['ancho']}x${resultado['alto']} '
      '(esperado ${resultado['altoEsperado']}) · px en pie=${resultado['enPie']}',
    );

    expect(
      resultado['alto'],
      closeTo(resultado['altoEsperado']! as num, 4),
      reason: 'el alto debe incluir la banda del pie',
    );
    expect(
      resultado['enPie'] as int,
      greaterThan(500),
      reason: 'no hay marca de agua en el pie derecho',
    );
  });
}
