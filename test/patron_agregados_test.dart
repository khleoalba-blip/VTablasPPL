// El aspecto del dibujo, el anillo y los agregados de la ventana de patrones.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/models/sorteo.dart';

/// Serie mínima: una tupla por sorteo (dd/mm/aa, turno, fijo).
List<Sorteo> _serie(List<(String, String, String)> datos) => <Sorteo>[
      for (final (fecha, turno, fijo) in datos)
        Sorteo(
          date: fecha,
          state: 'FL',
          draw: turno,
          numbers: '0-0-0',
          fijos: <String>[fijo],
        ),
    ];

List<CeldaOrigen> _celdas(List<(String, String, String)> datos) => <CeldaOrigen>[
      for (final (fecha, turno, fijo) in datos)
        CeldaOrigen(
          orden: ordenDeFecha(
            DateTime(
              2000 + int.parse(fecha.substring(6)),
              int.parse(fecha.substring(3, 5)),
              int.parse(fecha.substring(0, 2)),
            ),
          ),
          turno: turno,
          fijo: fijo,
        ),
    ];

void main() {
  test('la firma del aspecto guarda las relaciones, no los números', () {
    final base = firmaDeAspecto(<String>['33', '45']);
    expect(firmaDeAspecto(<String>['66', '45']), base);
    // Una pareja en la primera casilla pesa: 66 y 33 son igual de parejas.
    expect(firmaDeAspecto(<String>['66', '45']).contains('p1'), isTrue);
    // Compartir terminal cambia el aspecto.
    expect(firmaDeAspecto(<String>['77', '47']), isNot(base));
    // Compartir decena también.
    expect(firmaDeAspecto(<String>['33', '35']), isNot(base));
    // El inverso también.
    expect(firmaDeAspecto(<String>['34', '43']),
        isNot(firmaDeAspecto(<String>['34', '45'])));
    expect(firmaDeAspecto(<String>['56', '65']), firmaDeAspecto(<String>['34', '43']));
  });

  test('mantener aspecto descarta los dibujos que cambian sus repeticiones',
      () {
    final datos = _serie(<(String, String, String)>[
      ('05/01/26', 'M', '33'),
      ('07/01/26', 'E', '45'),
      ('05/02/26', 'M', '66'),
      ('07/02/26', 'E', '45'),
      ('05/03/26', 'M', '77'),
      ('07/03/26', 'E', '47'),
    ]);
    final indices = indicesDe(datos);
    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: _celdas(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'E', '45'),
      ]),
    )!;

    // Sin aspecto: la pareja vale por pareja y la decena por decena, así que
    // entran las tres fechas.
    final sueltos = buscarPatron(
      indices: indices,
      patron: patron,
      filtros: const FiltrosPatron(parejas: true, decena: true),
    );
    expect(sueltos.length, 3);

    // Con aspecto, el 77 y el 47 comparten terminal y el dibujo original no.
    final conAspecto = buscarPatron(
      indices: indices,
      patron: patron,
      filtros: const FiltrosPatron(
        parejas: true,
        decena: true,
        mantenerAspecto: true,
      ),
    );
    expect(conAspecto.length, 2);
    expect(
      conAspecto.any((c) => c.ordenAncla == 20260305),
      isFalse,
      reason: 'el 05/03 cambia las repeticiones internas del dibujo',
    );
  });

  test('mantener aspecto apaga el rotativo', () {
    final datos = _serie(<(String, String, String)>[
      ('05/01/26', 'M', '33'),
      ('07/01/26', 'E', '45'),
      ('05/02/26', 'M', '45'),
      ('07/02/26', 'E', '33'),
    ]);
    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: _celdas(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'E', '45'),
      ]),
    )!;
    // Rotativo encontraría el 05/02 (los fijos cambian de casilla), pero el
    // aspecto exige que cada uno esté donde estaba.
    final rotado = buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
      filtros: const FiltrosPatron(rotativo: true),
    );
    expect(rotado.length, 2);
    final conAspecto = buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
      filtros: const FiltrosPatron(rotativo: true, mantenerAspecto: true),
    );
    expect(conAspecto.length, 1);
  });

  test('los turnos de una aparición no se repiten', () {
    final datos = _serie(<(String, String, String)>[
      ('05/01/26', 'M', '33'),
      ('07/01/26', 'M', '45'),
      ('09/01/26', 'M', '12'),
      ('05/01/26', 'E', '33'),
      ('07/01/26', 'E', '45'),
      ('09/01/26', 'E', '77'),
    ]);
    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: _celdas(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'M', '45'),
      ]),
      objetivo: _celdas(<(String, String, String)>[
        ('09/01/26', 'M', '12'),
      ]).first,
    )!;

    final coincidencias = buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
      filtros: const FiltrosPatron(sinTurno: true),
    );
    expect(coincidencias.length, 2);
    for (final coincidencia in coincidencias) {
      expect(
        coincidencia.turnos.length,
        coincidencia.turnos.toSet().length,
        reason: 'la rejilla saldría duplicada',
      );
      expect(coincidencia.turnos, <String>[coincidencia.turno]);
      expect(coincidencia.objetivoTurno, coincidencia.turno);
    }
  });

  test('el anillo rodea el rectángulo del dibujo', () {
    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: _celdas(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'E', '45'),
      ]),
    )!;
    final anillo = anilloDePatron(patron);

    // El dibujo ocupa los días 0 y 2 en M y E: el anillo son la fila de arriba
    // y la de abajo, con los dos turnos. A los costados no hay turnos.
    expect(anillo.toSet(), <(int, String)>{
      (-1, 'M'),
      (-1, 'E'),
      (3, 'M'),
      (3, 'E'),
    });
  });

  test('el entorno agrupa los fijos del anillo por apariciones', () {
    final datos = _serie(<(String, String, String)>[
      ('05/01/26', 'M', '33'),
      ('07/01/26', 'E', '45'),
      ('04/01/26', 'M', '21'),
      ('08/01/26', 'M', '55'),
      ('05/01/26', 'E', '21'),
      ('05/02/26', 'M', '33'),
      ('07/02/26', 'E', '45'),
      ('04/02/26', 'M', '55'),
      ('08/02/26', 'M', '55'),
    ]);
    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: _celdas(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'E', '45'),
      ]),
    )!;
    final coincidencias = buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
    );
    expect(coincidencias.length, 2);

    final entorno = entornoDe(
      patron: patron,
      coincidencias: coincidencias,
      indices: indicesDe(datos),
    );
    expect(entorno.casillas, 4);
    expect(entorno.apariciones, 2);
    // El 55 sale en dos apariciones distintas; el 21 en una sola.
    expect(entorno.conteos.first.fijo, '55');
    expect(entorno.conteos.first.veces, 2);
    expect(entorno.conteos.first.total, 2);
    expect(entorno.conteos.first.porcentaje, '100.0 %');
    expect(entorno.conteos.any((c) => c.fijo == '21'), isTrue);
  });

  test('los objetivos se agrupan y las casillas vacías cuentan', () {
    const base = CoincidenciaPatron(
      estado: 'FL',
      turno: 'M',
      ordenAncla: 20260105,
      ordenHasta: 20260105,
      turnos: <String>['M'],
      claves: <String>{'20260105|M'},
      objetivoTurno: 'M',
    );
    final coincidencias = <CoincidenciaPatron>[
      base,
      const CoincidenciaPatron(
        estado: 'FL',
        turno: 'M',
        ordenAncla: 20260106,
        ordenHasta: 20260106,
        turnos: <String>['M'],
        claves: <String>{'20260106|M'},
        objetivoTurno: 'M',
        objetivoFijo: '77',
      ),
      const CoincidenciaPatron(
        estado: 'FL',
        turno: 'M',
        ordenAncla: 20260107,
        ordenHasta: 20260107,
        turnos: <String>['M'],
        claves: <String>{'20260107|M'},
        objetivoTurno: 'M',
        objetivoFijo: '77',
      ),
      const CoincidenciaPatron(
        estado: 'FL',
        turno: 'M',
        ordenAncla: 20260108,
        ordenHasta: 20260108,
        turnos: <String>['M'],
        claves: <String>{'20260108|M'},
        objetivoTurno: 'M',
        objetivoFijo: '12',
      ),
    ];

    final objetivos = objetivosDe(coincidencias);
    expect(objetivos.first.fijo, '77');
    expect(objetivos.first.veces, 2);
    expect(objetivos.first.total, 4);
    expect(objetivos.first.porcentaje, '50.0 %');
    expect(objetivos[1].fijo, '12');
    expect(objetivos.last.vacio, isTrue, reason: 'las vacías van al final');
    expect(objetivos.last.etiqueta, '—');
    expect(objetivos.last.veces, 1);
  });

  test('sin casilla objetivo no hay tarjeta de objetivos', () {
    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: _celdas(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'E', '45'),
      ]),
    )!;
    final coincidencias = buscarPatron(
      indices: indicesDe(_serie(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'E', '45'),
      ])),
      patron: patron,
    );
    expect(coincidencias, isNotEmpty);
    expect(objetivosDe(coincidencias), isEmpty);
  });
}
