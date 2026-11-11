import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/export/imagen_tabla.dart';
import 'package:vtablasppl/logic/tabla_builders.dart';
import 'package:vtablasppl/models/sorteo.dart';

List<Sorteo> _datos(int anio, String estado, {int meses = 3}) {
  final salida = <Sorteo>[];
  for (var mes = 1; mes <= meses; mes++) {
    for (var dia = 1; dia <= 28; dia++) {
      for (final turno in _turnosDe(estado)) {
        final n1 = (dia + mes) % 10;
        final n2 = (dia * 3) % 10;
        final n3 = (mes + 5) % 10;
        salida.add(
          Sorteo(
            date: '${dia.toString().padLeft(2, '0')}/'
                '${mes.toString().padLeft(2, '0')}/'
                '${(anio % 100).toString().padLeft(2, '0')}',
            state: estado,
            draw: turno,
            numbers: '$n1-$n2-$n3',
            fijos: <String>['$n2$n3', '$n3$n2'],
          ),
        );
      }
    }
  }
  return salida;
}

List<String> _turnosDe(String estado) =>
    kTurnosPorState[estado] ?? const <String>['M'];

void main() {
  testWidgets('el PNG por turnos dibuja todos los bloques sin recortar',
      (tester) async {
    final tabla = construirSensei(
      estado: 'GA',
      anio: 2026,
      meses: const <int>[1, 2, 3],
      sorteos: _datos(2026, 'GA'),
      colorDe: (fijo) => fijo == '23' ? const Color(0xFFFF0000) : null,
    );

    // Tres turnos (M, E, N) => tres bloques de 9 columnas + 2 separadores.
    expect(tabla.anchos.length, 29);
    expect(tabla.filas.length, greaterThan(10));

    final bytes = await tester.runAsync(() => renderizarTablaPng(tabla));
    expect(bytes, isNotNull);

    final resultado = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(bytes!);
      final frame = await codec.getNextFrame();
      final imagen = frame.image;
      final datos = await imagen.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final ancho = imagen.width;
      final alto = imagen.height;
      final pixeles = datos!.buffer.asUint8List();

      bool blanco(int x, int y) {
        final offset = (y * ancho + x) * 4;
        return pixeles[offset] > 245 &&
            pixeles[offset + 1] > 245 &&
            pixeles[offset + 2] > 245;
      }

      int noBlancos(int x0, int y0, int x1, int y1) {
        var total = 0;
        for (var y = y0; y < y1; y += 2) {
          for (var x = x0; x < x1; x += 2) {
            if (!blanco(x, y)) total++;
          }
        }
        return total;
      }

      // Si la imagen se cortara, la franja derecha o la inferior quedarían
      // completamente en blanco. Con el PNG completo ambas tienen contenido.
      final derecha = noBlancos((ancho * 0.8).toInt(), 0, ancho, alto);
      final abajo = noBlancos(0, (alto * 0.8).toInt(), ancho, alto);

      // El pie debe tener la marca de agua (esquinas inferiores derechas).
      final marca = noBlancos(ancho - 380, alto - 190, ancho, alto);

      return <String, Object>{
        'ancho': ancho,
        'alto': alto,
        'derecha': derecha,
        'abajo': abajo,
        'marca': marca,
      };
    });

    debugPrint(
      'PNG ${resultado!['ancho']}x${resultado['alto']} · '
      'px derecha=${resultado['derecha']} abajo=${resultado['abajo']} '
      'marca=${resultado['marca']}',
    );
    expect(resultado['ancho'], greaterThan(1500));
    expect(
      resultado['derecha'] as int,
      greaterThan(100),
      reason: 'la franja derecha quedó vacía: la imagen se cortó',
    );
    expect(
      resultado['abajo'] as int,
      greaterThan(100),
      reason: 'la franja inferior quedó vacía: la imagen se cortó',
    );
    expect(
      resultado['marca'] as int,
      greaterThan(500),
      reason: 'no se dibujó la marca de agua al pie',
    );
  });
}
