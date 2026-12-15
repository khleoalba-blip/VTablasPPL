// La última semana del año se asoma al año siguiente: esos días prestados no
// llevan etiqueta de enero ni el indicador de primer día del mes. El resto del
// año los sigue llevando.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/logic/tabla_builders.dart';
import 'package:vtablasppl/logic/tabla_model.dart';
import 'package:vtablasppl/models/sorteo.dart';

List<int> _todosLosMeses() => List<int>.generate(12, (i) => i + 1);

/// Sorteos completos de un año, con todos los turnos del estado.
List<Sorteo> _anioCompleto(int anio, String estado) {
  final salida = <Sorteo>[];
  for (var mes = 1; mes <= 12; mes++) {
    final dias = DateTime(anio, mes + 1, 0).day;
    for (var dia = 1; dia <= dias; dia++) {
      for (final turno in kTurnosPorState[estado]!) {
        salida.add(
          Sorteo(
            date: '${dia.toString().padLeft(2, '0')}/'
                '${mes.toString().padLeft(2, '0')}/'
                '${anio.toString().substring(2)}',
            state: estado,
            draw: turno,
            numbers: '1-2-3',
            fijos: <String>['${dia % 10}${mes % 10}', '34'],
          ),
        );
      }
    }
  }
  return salida;
}

TablaExportable _tabla(int anio) => construirSensei(
      estado: 'FL',
      anio: anio,
      meses: _todosLosMeses(),
      sorteos: _anioCompleto(anio, 'FL'),
      colorDe: (_) => null,
    );

void main() {
  test('la última semana del año no lleva ENE ni el indicador de primer día',
      () {
    final tabla = _tabla(2025);
    final filas = tabla.filas;
    final ultima = filas.last;

    for (final celda in ultima) {
      expect(
        celda.texto.contains('ENE'),
        isFalse,
        reason: 'la última semana no debe etiquetar enero: "${celda.texto}"',
      );
      expect(
        celda.texto.contains('°'),
        isFalse,
        reason: 'el 1 de enero prestado no es primer día del mes: '
            '"${celda.texto}"',
      );
    }

    // El 1 de enero de 2026 cae dentro de esa fila, pero no se pinta.
    expect(ultima.map((c) => c.texto).join('|'), isNot(contains('01')));
  });

  test('en el resto del año la etiqueta y el indicador siguen', () {
    final tabla = _tabla(2025);

    final etiquetas = <String>{};
    var conGrado = 0;
    for (final fila in tabla.filas.skip(2)) {
      for (final celda in fila) {
        if (celda.texto.length == 3 && celda.texto.contains(RegExp('[A-Z]'))) {
          etiquetas.add(celda.texto);
        }
        if (celda.texto.contains('°')) conGrado++;
      }
    }

    expect(etiquetas, contains('JUL'));
    expect(etiquetas, contains('DIC'),
        reason: 'diciembre empieza dentro del año y sí se etiqueta');
    // Enero se etiqueta una sola vez, en la primera semana del año, y esa
    // semana no es la última: la última etiqueta es DIC.
    expect(etiquetas, contains('ENE'));
    expect(tabla.filas.last.map((c) => c.texto).join('|'), isNot(contains('DIC')));
    expect(conGrado, greaterThanOrEqualTo(22),
        reason: 'los 12 primeros de mes de los dos turnos, menos enero');
  });

  test('solo los días del año son tocables', () {
    final tabla = _tabla(2025);
    final claves = <String>{};
    for (final fila in tabla.filas.skip(2)) {
      for (final celda in fila) {
        if (celda.clave != null) claves.add(celda.clave!);
      }
    }
    // Ninguna clave del 1 al 3 de enero de 2026: son días prestados.
    for (final dia in <int>[1, 2, 3]) {
      expect(
        claves.any((c) => c.startsWith('2026010$dia|')),
        isFalse,
        reason: 'el 0$dia/01/2026 no pertenece a la tabla de 2025',
      );
    }
    expect(claves.any((c) => c.startsWith('20251231|')), isTrue);
  });
}
