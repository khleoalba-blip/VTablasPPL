// La búsqueda en la rejilla de Cubabingo: la forma es la de la tabla (fila de
// día, columna de mes con turno) y las casillas de un turno que todavía no
// existía no cuentan.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/models/sorteo.dart';

Sorteo _s(String fecha, String turno, String fijo, {String estado = 'FL'}) =>
    Sorteo(
      date: fecha,
      state: estado,
      draw: turno,
      numbers: '0-0-0',
      fijos: <String>[fijo],
    );

DateTime _fecha(String fecha) => DateTime(
      2000 + int.parse(fecha.substring(6)),
      int.parse(fecha.substring(3, 5)),
      int.parse(fecha.substring(0, 2)),
    );

CeldaOrigen _celda(String fecha, String turno, String fijo) =>
    CeldaOrigen(orden: ordenDeFecha(_fecha(fecha)), turno: turno, fijo: fijo);

/// Todos los días de los meses pedidos, con los dos turnos de Florida.
List<Sorteo> _diasDelAnio(List<int> meses) {
  final salida = <Sorteo>[];
  for (final mes in meses) {
    final dias = DateTime(2026, mes + 1, 0).day;
    for (var dia = 1; dia <= dias; dia++) {
      for (final turno in <String>['M', 'E']) {
        salida.add(_s(
          '${dia.toString().padLeft(2, '0')}/'
          '${mes.toString().padLeft(2, '0')}/26',
          turno,
          '00',
        ));
      }
    }
  }
  return salida;
}

void _poner(List<Sorteo> datos, String fecha, String turno, String fijo) {
  final orden = ordenDeFecha(_fecha(fecha));
  for (var i = 0; i < datos.length; i++) {
    if (datos[i].orden != orden || datos[i].draw != turno) continue;
    datos[i] = _s(fecha, turno, fijo);
    return;
  }
  datos.add(_s(fecha, turno, fijo));
}

void main() {
  test('las columnas antes de enero son diciembre del ano anterior', () {
    final turnos = <String>['M', 'E'];
    expect(columnaCubabingo(1, 'M', turnos), 0);
    expect(columnaCubabingo(2, 'E', turnos), 3);
    // Una columna a la izquierda de enero cae en diciembre del ano anterior.
    expect(mesDeColumnaCubabingo(-1, turnos), (-1, 12, 'E'));
    expect(mesDeColumnaCubabingo(-2, turnos), (-1, 12, 'M'));
    // Y una columna despues de diciembre, en enero del siguiente.
    expect(mesDeColumnaCubabingo(24, turnos), (1, 1, 'M'));
  });

  test('en Cubabingo la figura se mide en filas de día y columnas de mes', () {
    final datos = _diasDelAnio(<int>[1, 2, 4, 5, 6, 7]);
    // El dibujo: 15 el 28/01 a la mañana y 71 el 02/02 a la tarde. En la tabla
    // eso son 26 filas hacia arriba y tres columnas a la derecha.
    _poner(datos, '28/01/26', 'M', '15');
    _poner(datos, '02/02/26', 'E', '71');
    // El candidato con la misma forma: 30/04 baja a la fila 4 y cruza a mayo.
    _poner(datos, '30/04/26', 'M', '15');
    _poner(datos, '04/05/26', 'E', '71');
    // El señuelo que encaja por días de calendario (30/06 → 05/07 son cinco
    // días), pero no por forma: cae en la fila 5 y no en la 4.
    _poner(datos, '30/06/26', 'M', '15');
    _poner(datos, '05/07/26', 'E', '71');

    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: <CeldaOrigen>[
        _celda('28/01/26', 'M', '15'),
        _celda('02/02/26', 'E', '71'),
      ],
    )!;

    final cuba = buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
      cubabingo: true,
    );
    expect(cuba.map((c) => c.ordenAncla), contains(20260430));
    expect(cuba.map((c) => c.ordenAncla), isNot(contains(20260630)));

    // La misma figura leída por días de calendario encuentra el otro.
    final calendario = buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
    );
    expect(calendario.map((c) => c.ordenAncla), contains(20260630));
    expect(calendario.map((c) => c.ordenAncla), isNot(contains(20260430)));
  });

  test('Cubabingo también devuelve el objetivo de cada aparición', () {
    final datos = _diasDelAnio(<int>[1, 2]);
    _poner(datos, '05/01/26', 'M', '15');
    _poner(datos, '07/01/26', 'E', '71');
    _poner(datos, '11/01/26', 'E', '33');
    _poner(datos, '05/02/26', 'M', '15');
    _poner(datos, '07/02/26', 'E', '71');
    _poner(datos, '11/02/26', 'E', '44');

    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: <CeldaOrigen>[
        _celda('05/01/26', 'M', '15'),
        _celda('07/01/26', 'E', '71'),
      ],
      objetivo: _celda('11/01/26', 'E', '33'),
    )!;

    final cuba = buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
      cubabingo: true,
    );
    final febrero = cuba.firstWhere((c) => c.ordenAncla == 20260205);
    expect(febrero.ordenObjetivo, 20260211);
    expect(febrero.objetivoTurno, 'E');
    expect(febrero.objetivoFijo, '44');
  });

  test('un turno que la lotería todavía no jugaba no cuenta como vacío', () {
    // Florida empezó con un solo turno y el otro vino después: en 2005 la
    // casilla objetivo no existía, no es que ese día no hubiera sorteo.
    final datos = <Sorteo>[
      _s('05/06/05', 'M', '33'),
      _s('07/06/05', 'M', '45'),
      _s('05/06/16', 'M', '33'),
      _s('07/06/16', 'M', '45'),
      _s('09/06/16', 'E', '11'),
      // 2017 ya juega los dos turnos, pero el 09/06 no hubo sorteo de la tarde.
      _s('05/06/17', 'M', '33'),
      _s('07/06/17', 'M', '45'),
      _s('10/06/17', 'E', '99'),
      _s('05/06/18', 'M', '33'),
      _s('07/06/18', 'M', '45'),
      _s('09/06/18', 'E', '11'),
    ];

    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: <CeldaOrigen>[
        _celda('05/06/18', 'M', '33'),
        _celda('07/06/18', 'M', '45'),
      ],
      objetivo: _celda('09/06/18', 'E', '11'),
    )!;

    for (final cubabingo in <bool>[false, true]) {
      final halladas = buscarPatron(
        indices: indicesDe(datos),
        patron: patron,
        cubabingo: cubabingo,
      );
      expect(
        halladas.map((c) => c.ordenAncla).toSet(),
        <int>{20160605, 20170605, 20180605},
      );
      final dosMilCinco =
          halladas.where((c) => c.ordenAncla == 20050605).toList();
      expect(dosMilCinco, isEmpty);
    }
  });
}
