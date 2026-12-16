// La jugada viaja con la predicción guardada y las predicciones viejas no se
// rompen al leerlas: los campos nuevos son opcionales.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';

void main() {
  test('la jugada sobrevive al JSON', () {
    const original = PrediccionGuardada(
      fecha: '2026-05-03T10:00:00.000',
      estado: 'FL',
      turno: 'M',
      ultimaFecha: '03/05/26',
      ordenUltimo: 3,
      top: <int>[23, 32],
      decena: 2,
      terminal: 3,
      total: 12,
      juego: <int>[23, 32, 7],
      juegoPorFijo: 33.33,
      juegoPremio: 2666.4,
      juegoProbabilidad: 3,
    );

    final vuelta = PrediccionGuardada.fromJson(original.toJson())!;

    expect(vuelta.juego, <int>[23, 32, 7]);
    expect(vuelta.juegoPorFijo, closeTo(33.33, 0.001));
    expect(vuelta.juegoPremio, closeTo(2666.4, 0.001));
    expect(vuelta.juegoProbabilidad, closeTo(3, 0.001));
    expect(vuelta.tieneJuego, isTrue);
    expect(vuelta.estado, 'FL');
    expect(vuelta.top, <int>[23, 32]);
    expect(vuelta.secuencia1, isFalse);
  });

  test('una predicción vieja se lee sin jugada', () {
    final vieja = PrediccionGuardada.fromJson(<String, dynamic>{
      'fecha': '2026-01-01T00:00:00.000',
      'estado': 'GA',
      'turno': 'N',
      'ultimaFecha': '31/12/25',
      'ordenUltimo': 1,
      'top': <dynamic>[1, 2, 3],
      'total': 12,
    })!;

    expect(vieja.juego, isEmpty);
    expect(vieja.juegoPorFijo, 0);
    expect(vieja.tieneJuego, isFalse);
    expect(vieja.top, <int>[1, 2, 3]);
    expect(vieja.decena, isNull);
  });

  test('el JSON no se llena de ceros', () {
    const sinJuego = PrediccionGuardada(
      fecha: '2026-05-03T10:00:00.000',
      estado: 'FL',
      turno: 'E',
      ultimaFecha: '03/05/26',
      ordenUltimo: 3,
      top: <int>[23],
      decena: null,
      terminal: null,
      total: 12,
    );

    final json = sinJuego.toJson();
    expect(json.containsKey('juego'), isFalse);
    expect(json.containsKey('juegoPorFijo'), isFalse);
    expect(json.containsKey('juegoPremio'), isFalse);
  });
}
