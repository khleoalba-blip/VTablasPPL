// El buscador de patrones: misma distancia entre casillas, mismas fechas
// relativas, sin importar el día de la semana ni el mes.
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

void main() {
  test('busca por distancia, no por día de la semana', () {
    final datos = _serie();
    // Dibujo: M del 5 de enero y E dos días después.
    final dibujo = DateTime(2026, 1, 5);
    _poner(datos, dibujo, 'M', '91');
    _poner(datos, dibujo.add(const Duration(days: 2)), 'E', '92');

    // La misma figura en otras dos fechas, con otros días de la semana.
    // (5 de enero de 2026 es lunes; 25 de enero es domingo.)
    _poner(datos, DateTime(2026, 1, 25), 'M', '91');
    _poner(datos, DateTime(2026, 1, 27), 'E', '92');
    _poner(datos, DateTime(2026, 2, 12), 'M', '91');
    _poner(datos, DateTime(2026, 2, 14), 'E', '92');

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        CeldaOrigen(orden: 20260107, turno: 'E', fijo: '92'),
      ],
    )!;

    expect(patron.celdas.length, 2);
    expect(patron.celdas.first.dias, 0);
    expect(patron.celdas.last.dias, 2);
    expect(patron.anchoDias, 3);

    final hallados = buscarPatron(datos: datos, patron: patron);
    expect(
      hallados.map((c) => c.ordenAncla).toList(),
      <int>[20260212, 20260125, 20260105],
      reason: 'de la más nueva a la más vieja',
    );
  });

  test('dos turnos del mismo día son distancia cero', () {
    final datos = _serie(dias: 40);
    _poner(datos, DateTime(2026, 1, 3), 'M', '93');
    _poner(datos, DateTime(2026, 1, 3), 'E', '94');
    _poner(datos, DateTime(2026, 1, 21), 'M', '93');
    _poner(datos, DateTime(2026, 1, 21), 'E', '94');

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        CeldaOrigen(orden: 20260103, turno: 'M', fijo: '93'),
        CeldaOrigen(orden: 20260103, turno: 'E', fijo: '94'),
      ],
    )!;

    expect(patron.celdas.every((c) => c.dias == 0), isTrue);
    final hallados = buscarPatron(datos: datos, patron: patron);
    expect(hallados.map((c) => c.ordenAncla), <int>[20260121, 20260103]);
  });

  test('informa qué salió después en el turno de la última casilla', () {
    final datos = _serie(dias: 40);
    _poner(datos, DateTime(2026, 1, 5), 'M', '95');
    _poner(datos, DateTime(2026, 1, 6), 'M', '96');
    _poner(datos, DateTime(2026, 1, 8), 'M', '97');

    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        CeldaOrigen(orden: 20260105, turno: 'M', fijo: '95'),
        CeldaOrigen(orden: 20260106, turno: 'M', fijo: '96'),
      ],
    )!;

    final hallado = buscarPatron(datos: datos, patron: patron).first;
    expect(hallado.ordenAncla, 20260105);
    expect(hallado.ordenHasta, 20260106);
    expect(hallado.siguienteOrden, 20260107);
    expect(hallado.siguienteFijo, isNotNull);
    expect(hallado.siguienteTurno, 'M');
  });

  test('con una sola casilla no hay patrón', () {
    expect(
      PatronTabla.construir(
        estado: 'GA',
        elegidas: <CeldaOrigen>[
          CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        ],
      ),
      isNull,
    );
  });

  test('repite la misma casilla dos veces y cuenta una', () {
    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        CeldaOrigen(orden: 20260106, turno: 'E', fijo: '92'),
      ],
    )!;
    expect(patron.cantidad, 2);
  });

  test('la huella cambia cuando cambia el dibujo', () {
    final uno = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        CeldaOrigen(orden: 20260106, turno: 'E', fijo: '92'),
      ],
    )!;
    final otro = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        CeldaOrigen(orden: 20260106, turno: 'E', fijo: '93'),
      ],
    )!;
    expect(uno.huella, isNot(otro.huella));
  });

  test('las fechas de la tabla se leen como días de calendario', () {
    expect(fechaDeOrden(20260105), DateTime(2026, 1, 5));
    expect(ordenDeFecha(DateTime(2026, 1, 5)), 20260105);
    expect(
      diasEntre(DateTime(2026, 1, 5), DateTime(2026, 1, 7)),
      2,
    );
    // Cambio de mes y de año.
    expect(diasEntre(DateTime(2025, 12, 30), DateTime(2026, 1, 2)), 3);
    expect(sumarDias(DateTime(2026, 1, 30), 3), DateTime(2026, 2, 2));
  });
}
