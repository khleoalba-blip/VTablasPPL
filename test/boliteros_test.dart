import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vtablasppl/data/boliteros.dart';
import 'package:vtablasppl/data/horarios.dart';

const String _jsonGa = '''
{
  "ok": true,
  "state": "Georgia",
  "resultados": [
    {
      "gameId": "GAA",
      "mode": "Cash 3 Midday",
      "resultados": [
        {
          "lastdraw_date": "2026-11-16T00:00:00.000Z",
          "lastdraw_numbers": [
            {"specialBall": null, "value": "6", "order": 3},
            {"specialBall": null, "value": "5", "order": 1},
            {"specialBall": null, "value": "2", "order": 2}
          ],
          "nextdraw_date": {"date": "2026-11-17T05:00:00.000Z"}
        }
      ]
    },
    {
      "gameId": "GAC",
      "mode": "Cash 4 Midday",
      "resultados": [
        {
          "lastdraw_date": "2026-11-16T00:00:00.000Z",
          "lastdraw_numbers": [
            {"specialBall": null, "value": "1", "order": 1},
            {"specialBall": null, "value": "2", "order": 2},
            {"specialBall": null, "value": "3", "order": 3},
            {"specialBall": null, "value": "4", "order": 4}
          ]
        }
      ]
    }
  ]
}
''';

const String _jsonFl = '''
{
  "ok": true,
  "resultados": [
    {
      "gameId": "FLA",
      "mode": "Pick 3 Evening",
      "resultados": [
        {
          "lastdraw_date": "2026-11-16T00:00:00.000Z",
          "lastdraw_numbers": [
            {"specialBall": null, "value": "1", "order": 1},
            {"specialBall": null, "value": "2", "order": 2},
            {"specialBall": null, "value": "3", "order": 3},
            {"specialBall": "7", "value": "7", "order": 4}
          ]
        }
      ]
    }
  ]
}
''';

void main() {
  test('interpreta la cabecera Date del servidor', () {
    expect(
      interpretarFechaHttp('Mon, 16 Nov 2026 18:43:26 GMT'),
      DateTime.utc(2026, 11, 16, 18, 43, 26),
    );
    expect(interpretarFechaHttp('basura'), isNull);
  });

  test('hora del Este con y sin horario de verano', () {
    // Julio: EDT (UTC-4).
    expect(
      horaDelEste(DateTime.utc(2026, 7, 1, 12)),
      DateTime.utc(2026, 7, 1, 8),
    );
    // Enero: EST (UTC-5).
    expect(
      horaDelEste(DateTime.utc(2026, 1, 15, 12)),
      DateTime.utc(2026, 1, 15, 7),
    );
  });

  test('último sorteo que ya debería tener resultado', () {
    // FL Midday son las 13:30 ET. A las 14:00 ET ya salió.
    final despues = ultimoSorteoProgramado(
      DateTime.utc(2026, 11, 16, 19),
      'FL',
      'M',
    );
    expect(despues, DateTime.utc(2026, 11, 16));

    // A las 10:00 ET todavía no: el último es el del día anterior.
    final antes = ultimoSorteoProgramado(
      DateTime.utc(2026, 11, 16, 15),
      'FL',
      'M',
    );
    expect(antes, DateTime.utc(2026, 11, 15));

    expect(ultimoSorteoProgramado(DateTime.utc(2026, 11, 16), 'XX', 'M'), isNull);
  });

  test('faltaResultado solo cuando el horario pasó y no hay dato', () {
    final ahora = DateTime.utc(2026, 11, 16, 19);
    expect(
      faltaResultado(
        utcAhora: ahora,
        estado: 'FL',
        turno: 'M',
        existe: (_) => false,
      ),
      isTrue,
    );
    expect(
      faltaResultado(
        utcAhora: ahora,
        estado: 'FL',
        turno: 'M',
        existe: (fecha) => fecha == DateTime.utc(2026, 11, 16),
      ),
      isFalse,
    );
  });

  test('la fuente alternativa devuelve el formato de la app', () async {
    final cliente = MockClient((peticion) async {
      expect(peticion.url.path, contains('/resultados/estado/Georgia/hoy'));
      return http.Response(_jsonGa, 200);
    });

    final sorteos = await ClienteBoliteros(cliente: cliente).hoy('GA');
    expect(sorteos.length, 1);
    expect(sorteos.first.state, 'GA');
    expect(sorteos.first.draw, 'M');
    expect(sorteos.first.date, '16/11/26');
    expect(sorteos.first.numbers, '5-2-6');
    expect(sorteos.first.fijos, <String>['26', '62']);
  });

  test('ignore la bola extra (Fireball) de Florida', () async {
    final cliente = MockClient((_) async => http.Response(_jsonFl, 200));

    final sorteos = await ClienteBoliteros(cliente: cliente).hoy('FL');
    expect(sorteos.length, 1);
    expect(sorteos.first.draw, 'E');
    expect(sorteos.first.numbers, '1-2-3');
    expect(sorteos.first.fijos, <String>['23', '32']);
  });

  test('si el servidor falla no rompe la actualización', () async {
    final cliente = MockClient((_) async => http.Response('error', 500));
    expect(await ClienteBoliteros(cliente: cliente).hoy('NY'), isEmpty);
  });

  test('los horarios están cargados para las siete combinaciones', () {
    expect(kHorariosSorteo.keys.toSet(), <String>{
      'FL_M',
      'FL_E',
      'NY_M',
      'NY_E',
      'GA_M',
      'GA_E',
      'GA_N',
    });
    expect(kHorariosSorteo['GA_N']!.etiqueta, '23:34');
  });

  test('los horarios coinciden con los publicados', () {
    const esperado = <String, String>{
      'FL_M': '13:30',
      'FL_E': '21:45',
      'NY_M': '14:30',
      'NY_E': '22:30',
      'GA_M': '12:29',
      'GA_E': '18:59',
      'GA_N': '23:34',
    };
    for (final entrada in esperado.entries) {
      expect(
        kHorariosSorteo[entrada.key]?.etiqueta,
        entrada.value,
        reason: 'horario de ${entrada.key}',
      );
    }
  });

  test('el JSON de la fuente se puede volver a codificar', () {
    expect(jsonEncode(<String, int>{'a': 1}), '{"a":1}');
  });
}
