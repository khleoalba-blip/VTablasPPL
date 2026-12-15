import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/asesor.dart';

void main() {
  group('conteo de fuentes del asesor', () {
    test('una familia no cuenta dos veces por aportar en dos sublistas', () {
      const fijo = FijoAsesorado(
        fijo: 27,
        puntaje: 3.0,
        razones: <String>[
          'Posición atrasada #1',
          'Posición atrasada #2',
          'Frecuencia #1',
        ],
      );

      expect(fijo.fuentes, 2);
    });

    test('el consenso usa familias distintas y no se presenta como probabilidad',
        () {
      const asesor = JugadaAsesorada(
        ranking: <FijoAsesorado>[
          FijoAsesorado(
            fijo: 27,
            puntaje: 3.0,
            razones: <String>[
              'Posición atrasada #1',
              'Posición atrasada #2',
              'Frecuencia #1',
            ],
          ),
        ],
        fuentes: 2,
        periodo: 'inicio a fin',
        totalSorteos: 500,
        decena: 2,
        terminal: 7,
        cuadrante: 2,
      );

      expect(asesor.consenso, 2);
      expect(asesor.confianza, 1.0);
      expect(asesor.fuerza, 'alta');
    });
  });
}
