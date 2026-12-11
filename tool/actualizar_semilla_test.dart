// Actualiza la semilla con los sorteos que faltan.
//
//     flutter test tool/actualizar_semilla_test.dart
//
// Descarga los años recientes de las siete series con el mismo scraper que usa
// la app, descarta lo que ya está y reescribe `assets/data/sorteos_seed.json`
// ordenado. Sirve para que los números medidos (rendimiento y laboratorio) se
// regeneren sobre datos al día y no sobre una foto vieja.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/data/scraper.dart';
import 'package:vtablasppl/models/sorteo.dart';

const String _ruta = 'assets/data/sorteos_seed.json';

void main() {
  test('actualiza la semilla', () async {
    final archivo = File(_ruta);
    final crudo = jsonDecode(archivo.readAsStringSync());
    final actuales = <Sorteo>[];
    for (final item in crudo as List<dynamic>) {
      if (item is Map) {
        final sorteo = Sorteo.fromJson(Map<String, dynamic>.from(item));
        if (sorteo != null) actuales.add(sorteo);
      }
    }

    final porClave = <String, Sorteo>{};
    for (final sorteo in actuales) {
      porClave[sorteo.clave] = sorteo;
    }
    final antes = porClave.length;
    final anioMaximo =
        actuales.map((s) => s.anio).reduce((a, b) => a > b ? a : b);
    stdout.writeln('antes: $antes sorteos · último año $anioMaximo');

    final scraper = ScraperLotteryCorner();
    final anios = <int>[
      for (var a = anioMaximo; a <= DateTime.now().year; a++) a,
    ];
    stdout.writeln('años a descargar: $anios');

    var agregados = 0;
    for (final anio in anios) {
      for (final entrada in kRutasScraping.entries) {
        final partes = entrada.key.split('_');
        final url = '$kBaseUrl${entrada.value.replaceAll('{anio}', '$anio')}';
        final html = await scraper.descargarHtml(url);
        if (html == null) {
          stdout.writeln('  $anio ${partes[0]}_${partes[1]}: sin página');
          continue;
        }
        final lista = scraper.parsear(html, partes[0], partes[1]);
        var nuevos = 0;
        for (final sorteo in lista) {
          if (!porClave.containsKey(sorteo.clave)) {
            porClave[sorteo.clave] = sorteo;
            nuevos++;
          }
        }
        agregados += nuevos;
        stdout.writeln(
          '  $anio ${partes[0]}_${partes[1]}: ${lista.length} leídos, '
          '$nuevos nuevos',
        );
      }
    }

    final todos = porClave.values.toList()
      ..sort((a, b) {
        final porFecha = a.orden.compareTo(b.orden);
        if (porFecha != 0) return porFecha;
        final porEstado = a.state.compareTo(b.state);
        if (porEstado != 0) return porEstado;
        return a.draw.compareTo(b.draw);
      });

    stdout.writeln('después: ${todos.length} sorteos (+$agregados)');

    final buffer = StringBuffer('[\n');
    for (var i = 0; i < todos.length; i++) {
      buffer.write('  ${jsonEncode(todos[i].toJson())}');
      buffer.write(i == todos.length - 1 ? '\n' : ',\n');
    }
    buffer.write(']\n');
    archivo.writeAsStringSync(buffer.toString());
    stdout.writeln('escrito $_ruta');

    expect(todos.length, greaterThan(antes));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
