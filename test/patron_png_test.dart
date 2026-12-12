// La imagen de la búsqueda de patrones: una fila por aparición.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/export/patron_png.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/models/sorteo.dart';

String _f(DateTime fecha) =>
    '${fecha.day.toString().padLeft(2, '0')}/'
    '${fecha.month.toString().padLeft(2, '0')}/'
    '${(fecha.year % 100).toString().padLeft(2, '0')}';

List<Sorteo> _serie() {
  final salida = <Sorteo>[];
  for (var d = 0; d < 40; d++) {
    final fecha = DateTime(2026, 1, 1 + d);
    for (final turno in <String>['M', 'E', 'N']) {
      final valor = (d * 3 + turno.codeUnitAt(0)) % 80;
      salida.add(
        Sorteo(
          date: _f(fecha),
          state: 'GA',
          draw: turno,
          numbers: '0-0-0',
          fijos: <String>[valor.toString().padLeft(2, '0')],
        ),
      );
    }
  }
  return salida;
}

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
}

void main() {
  test('la tabla del PNG lleva una columna por casilla y el objetivo', () {
    final datos = _serie();
    _poner(datos, DateTime(2026, 1, 5), 'M', '91');
    _poner(datos, DateTime(2026, 1, 7), 'E', '92');
    _poner(datos, DateTime(2026, 1, 9), 'N', '93');
    _poner(datos, DateTime(2026, 1, 20), 'M', '91');
    _poner(datos, DateTime(2026, 1, 22), 'E', '92');
    _poner(datos, DateTime(2026, 1, 24), 'N', '93');

    final indices = indicesDe(datos);
    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        const CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        const CeldaOrigen(orden: 20260107, turno: 'E', fijo: '92'),
      ],
      objetivo: const CeldaOrigen(orden: 20260109, turno: 'N', fijo: '93'),
    )!;
    final coincidencias = buscarPatron(indices: indices, patron: patron);

    final tabla = tablaDePatron(
      patron: patron,
      coincidencias: coincidencias,
      indices: indices,
      etiquetaFiltros: '',
    );

    final cabecera = tabla.filas.first.map((c) => c.texto).toList();
    expect(cabecera, <String>['#', 'Fecha', 'Serie', 'M 05/01', 'E 07/01',
      'Objetivo']);
    expect(tabla.filas.length, 1 + coincidencias.length);
    // Los fijos de cada aparición están en su columna.
    expect(tabla.filas[1].map((c) => c.texto).toList(), <String>[
      '1',
      '20/01/26 → 22/01/26',
      'GA · M',
      '91',
      '92',
      '93',
    ]);
    expect(tabla.anchos.length, 6);
  });

  test('se corta a las más recientes y lo dice', () {
    final datos = _serie();
    for (final dia in <int>[5, 10, 15, 20]) {
      _poner(datos, DateTime(2026, 1, dia), 'M', '91');
      _poner(datos, DateTime(2026, 1, dia + 1), 'M', '92');
    }

    final indices = indicesDe(datos);
    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        const CeldaOrigen(orden: 20260105, turno: 'M', fijo: '91'),
        const CeldaOrigen(orden: 20260106, turno: 'M', fijo: '92'),
      ],
    )!;
    final coincidencias = buscarPatron(indices: indices, patron: patron);
    expect(coincidencias.length, 4);

    final tabla = tablaDePatron(
      patron: patron,
      coincidencias: coincidencias,
      indices: indices,
      etiquetaFiltros: 'Rotativo',
      maximo: 2,
    );

    // Cabecera, dos filas y el aviso.
    expect(tabla.filas.length, 4);
    expect(tabla.filas.last.first.texto, contains('las 2 apariciones'));
    expect(tabla.filas.last.first.span, 5);
    expect(tabla.titulo, contains('4 apariciones'));
    expect(tabla.titulo, contains('Rotativo'));
  });
}
