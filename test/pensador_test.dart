// El pensador: las ventanas, los dígitos por posición, la semana del año y la
// charada del último fijo.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/asesor.dart';
import 'package:vtablasppl/logic/pensador.dart';
import 'package:vtablasppl/models/sorteo.dart';

/// Un sorteo con fecha, turno y fijo.
Sorteo _s(DateTime fecha, String fijo, {String turno = 'M'}) => Sorteo(
      date: '${fecha.day.toString().padLeft(2, '0')}/'
          '${fecha.month.toString().padLeft(2, '0')}/'
          '${(fecha.year % 100).toString().padLeft(2, '0')}',
      state: 'FL',
      draw: turno,
      // Las posiciones salen de los números del sorteo: el fijo de dos dígitos
      // es la decena y la terminal.
      numbers: '0-${fijo[0]}-${fijo[1]}',
      fijos: <String>[fijo],
    );

/// Serie diaria entre dos fechas, con el fijo que devuelva la función.
List<Sorteo> _diaria(
  DateTime desde,
  DateTime hasta,
  String Function(int i) fijo,
) {
  final salida = <Sorteo>[];
  var fecha = desde;
  var i = 0;
  while (!fecha.isAfter(hasta)) {
    salida.add(_s(fecha, fijo(i)));
    fecha = DateTime(fecha.year, fecha.month, fecha.day + 1);
    i++;
  }
  return salida;
}

void main() {
  test('las ventanas se cuentan desde el último sorteo', () {
    final serie = _diaria(
      DateTime(2026, 1, 1),
      DateTime(2026, 12, 10),
      (i) => '${i % 100}'.padLeft(2, '0'),
    );

    final tres = ventanaDe(serie, Horizonte.tresMeses);
    final anio = ventanaDe(serie, Horizonte.anioActual);
    final medio = ventanaDe(serie, Horizonte.medio);
    final todo = ventanaDe(serie, Horizonte.completo);

    expect(tres.length, lessThan(anio.length));
    expect(anio.length, serie.length);
    expect(medio.length, serie.length);
    expect(todo.length, serie.length);
    expect(tres.last.fecha, serie.last.fecha);
    // Los últimos tres meses son los de setiembre en adelante.
    expect(tres.first.fecha!.month, 9);
  });

  test('la semana del año va de domingo a domingo', () {
    // Del lunes 5 al sábado 10 de enero de 2026 caen en la misma semana; el
    // domingo 11 ya es la siguiente.
    final lunes = DateTime(2026, 1, 5);
    final sabado = DateTime(2026, 1, 10);
    final domingo = DateTime(2026, 1, 11);
    expect(semanaDelAnio(lunes), semanaDelAnio(sabado));
    expect(semanaDelAnio(domingo), semanaDelAnio(lunes) + 1);
    // El 1 de enero de 2026 (jueves) es la primera semana del año.
    expect(semanaDelAnio(DateTime(2026, 1, 1)), 0);
  });

  test('los sucesores se cuentan sobre la serie', () {
    final serie = <Sorteo>[
      _s(DateTime(2026, 1, 1), '05'),
      _s(DateTime(2026, 1, 2), '18'),
      _s(DateTime(2026, 1, 3), '05'),
      _s(DateTime(2026, 1, 4), '18'),
      _s(DateTime(2026, 1, 5), '05'),
      _s(DateTime(2026, 1, 6), '42'),
    ];

    final transicion = transicionDe(serie, 5);
    expect(transicion.total, 3);
    expect(transicion.sucesores.first.fijo, 18);
    expect(transicion.sucesores.first.veces, 2);
    expect(transicion.sucesores.last.fijo, 42);
    expect(transicion.porcentajeDe(transicion.sucesores.first), '67 %');
  });

  test('el estudio de dígitos ordena por salidas y cruza las posiciones', () {
    // Terminación 7 en todos los sorteos y decena 0 en la mayoría: esas dos
    // tienen que quedar primeras.
    final serie = _diaria(
      DateTime(2026, 1, 1),
      DateTime(2026, 6, 30),
      (i) => i % 4 == 0 ? '37' : '07',
    ).toList();

    final estudio = estudiarDigitos(serie);
    expect(estudio.vacio, isFalse);
    expect(estudio.decena, 0);
    expect(estudio.terminal, 7);
    expect(estudio.fijos.first, 7);
    expect(estudio.fijos, contains(37));
    // El cruce no repite fijos.
    expect(estudio.fijos.toSet().length, estudio.fijos.length);
  });

  test('la charada del último fijo usa la charada por número', () {
    final serie = _diaria(
      DateTime(2026, 1, 1),
      DateTime(2026, 12, 9),
      (i) => '${i % 100}'.padLeft(2, '0'),
    );

    final asesor = asesorar(
      datos: <Sorteo>[...serie, _s(DateTime(2026, 12, 10), '05')],
      estado: 'FL',
      turno: 'M',
      charada: <String, List<String>>{
        '05': <String>['MONJA', 'IGLESIA', 'VELA'],
      },
    );

    expect(asesor.vacio, isFalse);
    expect(asesor.ultimoFijo, '05');
    // La palabra es la primera de la charada por número.
    expect(asesor.ultimoPalabra, 'MONJA');
    expect(asesor.fuentes, greaterThanOrEqualTo(12));
    // Lo que salió detrás se mide sobre la serie, no con la cadena vieja.
    expect(asesor.transicion?.sucesores, isNotEmpty);
    expect(asesor.detalleFuentes.join(' '), contains('después del 05'));
    // La cadena de palabras de los extras ya no es una fuente del estudio.
    expect(
      FuenteAsesor.todas.any((f) => f.nombre == 'Charada del último fijo'),
      isFalse,
    );
  });

  test('los dobles cargados empujan a los dobles', () {
    // Una serie sin un solo doble en dos años: el estudio tiene que verlo.
    final serie = _diaria(
      DateTime(2025, 1, 1),
      DateTime(2026, 12, 9),
      (i) => '${(i % 9) * 10 + (i + 1) % 9}'.padLeft(2, '0'),
    );
    final asesor = asesorar(datos: serie, estado: 'FL', turno: 'M');
    expect(asesor.vacio, isFalse);
    expect(asesor.detalleFuentes.join(' '), contains('Dobles'));
  });
}
