import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/logic/tabla_builders.dart';
import 'package:vtablasppl/logic/tabla_model.dart';
import 'package:vtablasppl/models/sorteo.dart';

void main() {
  group('semanasDelAnio', () {
    test('2025 completo tiene 53 semanas, todas domingo', () {
      final semanas = semanasDelAnio(2025, List<int>.generate(12, (i) => i + 1));

      expect(semanas.length, 53);
      expect(semanas.first, DateTime(2024, 12, 29));
      expect(semanas.last, DateTime(2025, 12, 28));

      for (final semana in semanas) {
        expect(semana.weekday, DateTime.sunday,
            reason: 'la semana ${semana.toIso8601String()} no empieza domingo');
      }
    });

    test('cada semana avanza exactamente 7 días de calendario', () {
      final semanas = semanasDelAnio(2025, List<int>.generate(12, (i) => i + 1));
      for (var i = 1; i < semanas.length; i++) {
        final anterior = semanas[i - 1];
        final esperado =
            DateTime(anterior.year, anterior.month, anterior.day + 7);
        expect(
          semanas[i],
          esperado,
          reason: 'salto raro entre ${anterior.day}/${anterior.month} y '
              '${semanas[i].day}/${semanas[i].month}',
        );
      }
    });

    test('no repite la semana compartida entre dos meses', () {
      // Marzo y abril de 2025 comparten la semana del 30 de marzo.
      final semanas = semanasDelAnio(2025, <int>[3, 4]);
      final claves = semanas
          .map((s) => '${s.year}-${s.month}-${s.day}')
          .toSet();
      expect(claves.length, semanas.length, reason: 'hay semanas repetidas');

      final marzoAbril = semanas.where((s) => s.month == 3 || s.month == 4);
      expect(
        marzoAbril.where((s) => s.month == 3 && s.day == 30).length,
        1,
        reason: 'la semana del 30/03 aparece más de una vez',
      );
    });
  });

  test('la tabla por turnos de 2025 no repite filas', () {
    final sorteos = <Sorteo>[];
    for (var mes = 1; mes <= 12; mes++) {
      final dias = DateTime(2025, mes + 1, 0).day;
      for (var dia = 1; dia <= dias; dia++) {
        for (final turno in kTurnosPorState['FL']!) {
          sorteos.add(
            Sorteo(
              date: '${dia.toString().padLeft(2, '0')}/'
                  '${mes.toString().padLeft(2, '0')}/25',
              state: 'FL',
              draw: turno,
              numbers: '1-2-3',
              fijos: <String>[
                '${dia % 10}${mes % 10}',
                '${mes % 10}${dia % 10}',
              ],
            ),
          );
        }
      }
    }

    final tabla = construirSensei(
      estado: 'FL',
      anio: 2025,
      meses: List<int>.generate(12, (i) => i + 1),
      sorteos: sorteos,
      colorDe: (_) => null,
    );

    // fila 0 = título del bloque, fila 1 = cabecera de días
    final semanas = tabla.filas.length - 2;
    expect(semanas, 53, reason: 'deberían ser 53 semanas, no $semanas');

    String firma(List<CeldaTabla> fila) =>
        fila.map((c) => c.texto).join('|');

    for (var i = 1; i < tabla.filas.length; i++) {
      expect(
        firma(tabla.filas[i]),
        isNot(firma(tabla.filas[i - 1])),
        reason: 'la fila ${i + 1} está repetida',
      );
    }
  });
}
