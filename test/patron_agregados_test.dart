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

List<Sorteo> _serieGa(List<(String, String, String)> datos) => <Sorteo>[
      for (final (fecha, turno, fijo) in datos)
        Sorteo(
          date: fecha,
          state: 'GA',
          draw: turno,
          numbers: '0-0-0',
          fijos: <String>[fijo],
        ),
    ];

List<CeldaOrigen> _celdasGa(List<(String, String, String)> datos) =>
    <CeldaOrigen>[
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
  test('sin turno conserva la geometría de patrones que ocupan M y E', () {
    final datos = _serieGa(<(String, String, String)>[
      ('05/01/26', 'M', '33'),
      ('07/01/26', 'E', '45'),
      ('05/02/26', 'E', '33'),
      ('07/02/26', 'N', '45'),
      // Señuelo: ambos fijos en M no forman la misma geometría.
      ('05/03/26', 'M', '33'),
      ('07/03/26', 'M', '45'),
    ]);
    final indices = indicesDe(datos);
    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: _celdasGa(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'E', '45'),
      ]),
    )!;

    final coincidencias = buscarPatron(
      indices: indices,
      patron: patron,
      filtros: const FiltrosPatron(sinTurno: true),
    );
    final corrida = coincidencias.firstWhere(
      (c) => c.ordenAncla == 20260205,
    );
    expect(corrida.turno, 'E');
    expect(corrida.claves, <String>{
      '20260205|E',
      '20260207|N',
    });
    expect(coincidencias.map((c) => c.ordenAncla), isNot(contains(20260305)));
  });

  test('búsqueda global conserva las columnas relativas en otra lotería', () {
    final datos = <Sorteo>[
      ..._serieGa(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'E', '45'),
      ]),
      ..._serieGa(<(String, String, String)>[
        ('05/02/26', 'E', '33'),
        ('07/02/26', 'N', '45'),
      ]),
    ];
    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: _celdasGa(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'E', '45'),
      ]),
    )!;
    final coincidencias = buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
      filtros: const FiltrosPatron(global: true),
    );
    expect(
      coincidencias.any((c) =>
          c.estado == 'GA' &&
          c.ordenAncla == 20260205 &&
          c.claves.contains('20260207|N')),
      isTrue,
    );
  });

  test('una figura de tres columnas no entra en una lotería de dos turnos',
      () {
    final datos = _serieGa(<(String, String, String)>[
      ('05/01/26', 'M', '11'),
      ('07/01/26', 'E', '22'),
      ('09/01/26', 'N', '33'),
      ('05/02/26', 'M', '11'),
      ('07/02/26', 'E', '22'),
      ('09/02/26', 'N', '33'),
    ]);
    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: _celdasGa(<(String, String, String)>[
        ('05/01/26', 'M', '11'),
        ('07/01/26', 'E', '22'),
        ('09/01/26', 'N', '33'),
      ]),
    )!;

    // La misma figura, pero Florida solo juega dos turnos: en su rejilla la
    // tercera columna se sale y la figura no cabe. No se inventa un resultado.
    final global = buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
      filtros: const FiltrosPatron(global: true, mantenerAspecto: true),
    );
    expect(global, isNotEmpty);
    expect(global.every((c) => c.estado == 'GA'), isTrue);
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

  test('el entorno son las casillas adyacentes, con la semana como límite',
      () {
    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: _celdas(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'E', '45'),
      ]),
    )!;
    final anillo = anilloDePatron(patron).toSet();

    // El 05/01/26 es lunes: el dibujo cae en las columnas 1 (M) y 3 (E) de la
    // semana. Cada casilla tiene sus ocho vecinas, las de adentro de la
    // semana; las que se saldrían por el borde no existen.
    expect(anillo, <(int, String)>{
      (-8, 'M'), (-7, 'M'), (-6, 'M'), (-1, 'M'),
      (1, 'M'), (6, 'M'), (7, 'M'), (8, 'M'),
      (-6, 'E'), (-5, 'E'), (-4, 'E'), (1, 'E'),
      (3, 'E'), (8, 'E'), (9, 'E'), (10, 'E'),
    });
    // Ninguna casilla del dibujo entra en su propio entorno.
    expect(anillo.contains((0, 'M')), isFalse);
    expect(anillo.contains((2, 'E')), isFalse);
  });

  test('mantener aspecto no deja que la figura cruce el borde de la semana',
      () {
    // Lunes: 33 el lunes y 45 el miércoles (columnas 1 y 3 de la semana).
    final datos = _serie(<(String, String, String)>[
      ('05/01/26', 'M', '33'),
      ('07/01/26', 'M', '45'),
      // Martes: el mismo dibujo corrido una columna, entero dentro de la
      // semana (columnas 2 y 4).
      ('06/01/26', 'M', '33'),
      ('08/01/26', 'M', '45'),
      // Sábado: las mismas distancias en días, pero la casilla del miércoles
      // se iría al lunes de la otra semana: la figura se deforma.
      ('10/01/26', 'M', '33'),
      ('12/01/26', 'M', '45'),
    ]);
    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: _celdas(<(String, String, String)>[
        ('05/01/26', 'M', '33'),
        ('07/01/26', 'M', '45'),
      ]),
    )!;

    // Sin el filtro entran los dos: las distancias en días son las mismas.
    final sueltas = buscarPatron(indices: indicesDe(datos), patron: patron);
    expect(sueltas.map((c) => c.ordenAncla), containsAll(<int>[
      20260106,
      20260110,
    ]));

    // Con el aspecto, el sábado queda afuera: la figura no se ve igual.
    final enteras = buscarPatron(
      indices: indicesDe(datos),
      patron: patron,
      filtros: const FiltrosPatron(mantenerAspecto: true),
    );
    expect(enteras.map((c) => c.ordenAncla), contains(20260106));
    expect(enteras.map((c) => c.ordenAncla), isNot(contains(20260110)));
  });

  test('el entorno de cada coincidencia usa sus propias fechas y turnos', () {
    const coincidencia = CoincidenciaPatron(
      estado: 'GA',
      turno: 'E',
      ordenAncla: 20260205,
      ordenHasta: 20260207,
      turnos: <String>['E', 'N'],
      claves: <String>{
        '20260205|E',
        '20260207|N',
      },
    );
    final anillo = anilloDeCoincidencia(coincidencia);
    expect(anillo, contains('20260204|E'));
    expect(anillo, contains('20260206|E'));
    expect(anillo, contains('20260206|N'));
    // El domingo 08/02 está en la primera columna de la fila siguiente;
    // no es vecina horizontal del sábado 07/02: el borde semanal no envuelve.
    expect(anillo, isNot(contains('20260208|N')));
    expect(anillo, contains('20260214|N'));
    expect(anillo, isNot(contains('20260205|M')));
    expect(anillo.intersection(coincidencia.claves), isEmpty);
  });

  test('el entorno agrupa los fijos del anillo por apariciones', () {
    final datos = _serie(<(String, String, String)>[
      ('05/01/26', 'M', '33'),
      ('07/01/26', 'E', '45'),
      ('04/01/26', 'M', '21'),
      ('06/01/26', 'M', '55'),
      ('05/02/26', 'M', '33'),
      ('07/02/26', 'E', '45'),
      ('04/02/26', 'M', '55'),
      ('06/02/26', 'M', '55'),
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
    expect(entorno.casillas, 16);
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
