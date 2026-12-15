// El buscador de patrones: misma distancia entre casillas, objetivo y filtros.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/models/sorteo.dart';

String _f(DateTime fecha) =>
    '${fecha.day.toString().padLeft(2, '0')}/'
    '${fecha.month.toString().padLeft(2, '0')}/'
    '${(fecha.year % 100).toString().padLeft(2, '0')}';

/// Serie sintética: valores 00..79, así cualquier fijo ≥ 90 es una marca
/// plantada a mano.
List<Sorteo> _serie({int dias = 60, String estado = 'GA'}) {
  final salida = <Sorteo>[];
  for (var d = 0; d < dias; d++) {
    final fecha = DateTime(2026, 1, 1 + d);
    for (final turno in kTurnosPorState[estado]!) {
      final valor = (d * 7 + turno.codeUnitAt(0)) % 80;
      salida.add(
        Sorteo(
          date: _f(fecha),
          state: estado,
          draw: turno,
          numbers: '0-0-0',
          fijos: <String>[valor.toString().padLeft(2, '0')],
        ),
      );
    }
  }
  return salida;
}

/// Cambia el fijo de una casilla concreta.
void _poner(List<Sorteo> datos, DateTime fecha, String turno, String fijo) {
  final orden = fecha.year * 10000 + fecha.month * 100 + fecha.day;
  for (var i = 0; i < datos.length; i++) {
    if (datos[i].orden == orden && datos[i].draw == turno) {
      datos[i] = Sorteo(
        date: datos[i].date,
        state: datos[i].state,
        draw: datos[i].draw,
        numbers: datos[i].numbers,
        fijos: <String>[fijo],
      );
      return;
    }
  }
  throw StateError('casilla inexistente');
}

CeldaOrigen _celda(int orden, String turno, String fijo) =>
    CeldaOrigen(orden: orden, turno: turno, fijo: fijo);

List<CoincidenciaPatron> _buscar(
  List<Sorteo> datos,
  PatronTabla patron, {
  FiltrosPatron filtros = FiltrosPatron.nada,
}) =>
    buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
      filtros: filtros,
    );

void main() {
  test('busca por distancia, no por día de la semana', () {
    final datos = _serie();
    // Dibujo: M del 5 de enero y E dos días después.
    _poner(datos, DateTime(2026, 1, 5), 'M', '91');
    _poner(datos, DateTime(2026, 1, 7), 'E', '92');
    // La misma figura con otros días de la semana (el 5/1/26 es lunes).
    _poner(datos, DateTime(2026, 1, 25), 'M', '91');
    _poner(datos, DateTime(2026, 1, 27), 'E', '92');
    _poner(datos, DateTime(2026, 2, 12), 'M', '91');
    _poner(datos, DateTime(2026, 2, 14), 'E', '92');

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '91'),
        _celda(20260107, 'E', '92'),
      ],
    )!;

    expect(patron.celdas.length, 2);
    expect(patron.celdas.last.dias, 2);

    final hallados = _buscar(datos, patron);
    expect(
      hallados.map((c) => c.ordenAncla).toList(),
      <int>[20260212, 20260125, 20260105],
      reason: 'de la más nueva a la más vieja',
    );
    expect(hallados.first.serie, 'GA · M');
  });

  test('el objetivo no entra en la comparación y se lee en cada aparición',
      () {
    final datos = _serie();
    _poner(datos, DateTime(2026, 1, 3), 'M', '95');
    _poner(datos, DateTime(2026, 1, 4), 'M', '96');
    _poner(datos, DateTime(2026, 1, 5), 'M', '41'); // objetivo
    _poner(datos, DateTime(2026, 1, 20), 'M', '95');
    _poner(datos, DateTime(2026, 1, 21), 'M', '96');
    _poner(datos, DateTime(2026, 1, 22), 'M', '07'); // objetivo

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260103, 'M', '95'),
        _celda(20260104, 'M', '96'),
      ],
      objetivo: _celda(20260105, 'M', '41'),
    )!;

    expect(patron.objetivoDias, 2);
    final hallados = _buscar(datos, patron);
    expect(hallados.map((c) => c.objetivoFijo), <String>['07', '41']);
    expect(hallados.first.objetivoTurno, 'M');
    expect(hallados.first.ordenObjetivo, 20260122);
  });

  test('el objetivo puede ser una casilla vacía', () {
    final datos = _serie(dias: 40);
    // Se borra el sorteo del 6 de enero para dejar la casilla vacía.
    datos.removeWhere((s) => s.orden == 20260106 && s.draw == 'N');
    _poner(datos, DateTime(2026, 1, 5), 'M', '93');
    _poner(datos, DateTime(2026, 1, 7), 'E', '94');
    _poner(datos, DateTime(2026, 1, 20), 'M', '93');
    _poner(datos, DateTime(2026, 1, 22), 'E', '94');

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '93'),
        _celda(20260107, 'E', '94'),
      ],
      objetivo: _celda(20260106, 'N', ''),
    )!;

    final hallados = _buscar(datos, patron);
    expect(hallados.length, 2);
    // El 6 de enero no tiene N, pero el 21 sí: se lee lo que haya.
    expect(hallados.first.objetivoFijo, isNotNull);
    expect(hallados.last.objetivoFijo, isNull);
  });

  test('rotativo: los mismos fijos en otra casilla', () {
    final datos = _serie(dias: 30);
    _poner(datos, DateTime(2026, 1, 5), 'M', '91');
    _poner(datos, DateTime(2026, 1, 6), 'M', '92');
    // Invertidos: primero 92 y al día siguiente 91.
    _poner(datos, DateTime(2026, 1, 12), 'M', '92');
    _poner(datos, DateTime(2026, 1, 13), 'M', '91');

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '91'),
        _celda(20260106, 'M', '92'),
      ],
    )!;

    expect(_buscar(datos, patron).map((c) => c.ordenAncla), <int>[20260105]);
    expect(
      _buscar(datos, patron, filtros: const FiltrosPatron(rotativo: true))
          .map((c) => c.ordenAncla),
      <int>[20260112, 20260105],
    );
  });

  test('decena y terminal comparan una sola mitad', () {
    final datos = _serie(dias: 30);
    _poner(datos, DateTime(2026, 1, 5), 'M', '73');
    _poner(datos, DateTime(2026, 1, 6), 'M', '10');
    _poner(datos, DateTime(2026, 1, 15), 'M', '75'); // misma decena
    _poner(datos, DateTime(2026, 1, 16), 'M', '10');
    _poner(datos, DateTime(2026, 1, 20), 'M', '43'); // misma terminal
    _poner(datos, DateTime(2026, 1, 21), 'M', '10');

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '73'),
        _celda(20260106, 'M', '10'),
      ],
    )!;

    expect(_buscar(datos, patron).length, 1);

    // Comparar una sola mitad deja pasar otros dias: se comprueba que entre
    // los hallados estan los plantados y que no entra el de la otra mitad.
    final decenas = _buscar(
      datos,
      patron,
      filtros: const FiltrosPatron(decena: true),
    ).map((c) => c.ordenAncla);
    expect(decenas, contains(20260115));
    expect(decenas, contains(20260105));
    expect(decenas, isNot(contains(20260120)));

    final terminales = _buscar(
      datos,
      patron,
      filtros: const FiltrosPatron(terminal: true),
    ).map((c) => c.ordenAncla);
    expect(terminales, contains(20260120));
    expect(terminales, contains(20260105));
    expect(terminales, isNot(contains(20260115)));
  });

  test('parejas: cualquier pareja vale por la dibujada', () {
    final datos = _serie(dias: 30);
    _poner(datos, DateTime(2026, 1, 5), 'M', '44');
    _poner(datos, DateTime(2026, 1, 6), 'M', '10');
    _poner(datos, DateTime(2026, 1, 12), 'M', '77'); // pareja distinta
    _poner(datos, DateTime(2026, 1, 13), 'M', '10');
    _poner(datos, DateTime(2026, 1, 19), 'M', '45'); // no es pareja
    _poner(datos, DateTime(2026, 1, 20), 'M', '10');

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '44'),
        _celda(20260106, 'M', '10'),
      ],
    )!;

    expect(_buscar(datos, patron).length, 1);
    expect(
      _buscar(datos, patron, filtros: const FiltrosPatron(parejas: true))
          .map((c) => c.ordenAncla),
      <int>[20260112, 20260105],
    );
  });

  test('sin turno busca el dibujo en los otros turnos', () {
    final datos = _serie(dias: 30);
    _poner(datos, DateTime(2026, 1, 5), 'M', '91');
    _poner(datos, DateTime(2026, 1, 6), 'M', '92');
    // La misma figura, toda en E.
    _poner(datos, DateTime(2026, 1, 20), 'E', '91');
    _poner(datos, DateTime(2026, 1, 21), 'E', '92');

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '91'),
        _celda(20260106, 'M', '92'),
      ],
    )!;

    expect(_buscar(datos, patron).length, 1);
    final conTurno =
        _buscar(datos, patron, filtros: const FiltrosPatron(sinTurno: true));
    expect(conTurno.map((c) => c.serie), containsAll(<String>['GA · E', 'GA · M']));
  });

  test('global busca en las tres loterías', () {
    final datos = _serie(dias: 30);
    _poner(datos, DateTime(2026, 1, 5), 'M', '91');
    _poner(datos, DateTime(2026, 1, 6), 'M', '92');

    // La misma figura en Florida.
    final ga = _serie(dias: 30);
    _poner(ga, DateTime(2026, 1, 10), 'M', '91');
    _poner(ga, DateTime(2026, 1, 11), 'M', '92');

    final juntos = <Sorteo>[
      ...datos,
      for (final s in ga)
        Sorteo(
          date: s.date,
          state: 'FL',
          draw: s.draw,
          numbers: s.numbers,
          fijos: s.fijos,
        ),
    ];

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '91'),
        _celda(20260106, 'M', '92'),
      ],
    )!;

    expect(_buscar(juntos, patron).length, 1);
    final global = _buscar(
      juntos,
      patron,
      filtros: const FiltrosPatron(global: true, sinTurno: true),
    );
    expect(global.map((c) => c.serie), contains('FL · M'));
  });

  test('respetar semana y día del mes acotan el ancla', () {
    final datos = _serie(dias: 60);
    // El 5/1/26 es lunes y día 5.
    _poner(datos, DateTime(2026, 1, 5), 'M', '91');
    _poner(datos, DateTime(2026, 1, 6), 'M', '92');
    _poner(datos, DateTime(2026, 1, 12), 'M', '91'); // lunes, día 12
    _poner(datos, DateTime(2026, 1, 13), 'M', '92');
    _poner(datos, DateTime(2026, 1, 15), 'M', '91'); // jueves, día 15
    _poner(datos, DateTime(2026, 1, 16), 'M', '92');

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '91'),
        _celda(20260106, 'M', '92'),
      ],
    )!;

    expect(_buscar(datos, patron).length, 3);
    expect(
      _buscar(datos, patron, filtros: const FiltrosPatron(semana: true))
          .map((c) => c.ordenAncla),
      <int>[20260112, 20260105],
    );
    expect(
      _buscar(datos, patron, filtros: const FiltrosPatron(diaMes: true))
          .map((c) => c.ordenAncla),
      <int>[20260105],
    );
  });

  test('la ventana abarca el objetivo aunque caiga fuera del dibujo', () {
    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '91'),
        _celda(20260106, 'M', '92'),
      ],
      objetivo: _celda(20260112, 'M', '93'),
    )!;

    expect(patron.diasMin, 0);
    expect(patron.diasMax, 7);

    final antes = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '91'),
        _celda(20260106, 'M', '92'),
      ],
      objetivo: _celda(20260102, 'M', '93'),
    )!;

    expect(antes.diasMin, -3);
    expect(antes.diasMax, 1);
    expect(antes.turnos, <String>['M']);
  });

  test('con una sola casilla no hay patrón', () {
    expect(
      PatronTabla.construir(
        estado: 'GA',
        elegidas: <CeldaOrigen>[_celda(20260105, 'M', '91')],
      ),
      isNull,
    );
  });

  test('repite la misma casilla dos veces y cuenta una', () {
    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        _celda(20260105, 'M', '91'),
        _celda(20260105, 'M', '91'),
        _celda(20260106, 'E', '92'),
      ],
    )!;
    expect(patron.cantidad, 2);
  });

  test('los filtros se describen solos', () {
    expect(const FiltrosPatron().activo, isFalse);
    expect(const FiltrosPatron().resumen,
        'Los mismos fijos en las mismas posiciones.');
    expect(
      const FiltrosPatron(rotativo: true, decena: true).etiquetas,
      <String>['Rotativo', 'Decena'],
    );
    expect(const FiltrosPatron(global: true).cantidad, 1);
  });

  test('las fechas de la tabla se leen como días de calendario', () {
    expect(fechaDeOrden(20260105), DateTime(2026, 1, 5));
    expect(ordenDeFecha(DateTime(2026, 1, 5)), 20260105);
    expect(diasEntre(DateTime(2026, 1, 5), DateTime(2026, 1, 7)), 2);
    expect(diasEntre(DateTime(2025, 12, 30), DateTime(2026, 1, 2)), 3);
    expect(sumarDias(DateTime(2026, 1, 30), 3), DateTime(2026, 2, 2));
  });
}
