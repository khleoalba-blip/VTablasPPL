// La imagen del patrón: mismo contenido que la ventana y nada fuera del lienzo.
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/export/patron_imagen.dart';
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
  TestWidgetsFlutterBinding.ensureInitialized();

  test('la imagen del patrón se genera con su ancho fijo', () async {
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
    expect(coincidencias, isNotEmpty);

    final bytes = await renderizarPatronPng(
      patron: patron,
      coincidencias: coincidencias,
      indices: indices,
      filtros: const FiltrosPatron(rotativo: true),
      colorDe: (_) => null,
      sorteosBuscados: datos.length,
    );

    expect(bytes.length, greaterThan(2000));

    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final imagen = frame.image;
    expect(imagen.width, 1440, reason: '720 lógicos por escala 2');
    expect(imagen.height, greaterThan(400));
    // Una tarjeta por aparición no puede dar una tira: la imagen crece a lo
    // alto, nunca a lo ancho.
    expect(imagen.height, greaterThan(imagen.width ~/ 2));
    imagen.dispose();
  });

  test('sin apariciones la imagen también sale', () async {
    final datos = _serie();
    final indices = indicesDe(datos);
    final patron = PatronTabla.construir(
      estado: 'GA',
      elegidas: <CeldaOrigen>[
        const CeldaOrigen(orden: 20260105, turno: 'M', fijo: '97'),
        const CeldaOrigen(orden: 20260107, turno: 'E', fijo: '98'),
      ],
    )!;

    final bytes = await renderizarPatronPng(
      patron: patron,
      coincidencias: const <CoincidenciaPatron>[],
      indices: indices,
      filtros: FiltrosPatron.nada,
      colorDe: (_) => null,
      sorteosBuscados: datos.length,
    );
    expect(bytes.length, greaterThan(1500));
  });
}
