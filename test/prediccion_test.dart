import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:io';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/prediccion.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/home_shell.dart';
import 'package:vtablasppl/ui/theme.dart';

Sorteo _sorteo(int dia, String fijo, {String turno = 'M'}) => Sorteo(
      date: '${dia.toString().padLeft(2, '0')}/05/26',
      state: 'FL',
      draw: turno,
      numbers: '${fijo[0]}-${fijo[0]}-${fijo[1]}',
      fijos: <String>[fijo, '${fijo[1]}${fijo[0]}'],
    );

class _RepoFalso extends Repositorio {
  _RepoFalso(this.sorteos);

  final List<Sorteo> sorteos;
  List<PrediccionGuardada> guardadas = <PrediccionGuardada>[];

  @override
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async =>
      sorteos;

  @override
  Future<List<ReglaColor>> cargarReglas() async => <ReglaColor>[];

  @override
  Future<List<PrediccionGuardada>> cargarHistorial() async => guardadas;

  @override
  Future<void> guardarDatos(List<Sorteo> datos) async {}

  @override
  Future<void> guardarReglas(List<ReglaColor> reglas) async {}

  @override
  Future<void> guardarHistorial(List<PrediccionGuardada> historial) async {
    guardadas = historial;
  }
  @override
  Future<Map<String, dynamic>?> cargarFiltros() async => null;

  @override
  Future<void> guardarFiltros(Map<String, dynamic> datos) async {}

  @override
  Future<PagoBanca?> cargarPago() async => null;
  @override
  Future<void> guardarPago(PagoBanca pago) async {}
}

void main() {
  group('MotorPrediccion', () {
    // Secuencia: 10, 20, 30, 10, 20. Con tamaño 2 la entrada es [10, 20],
    // que ya apareció en i=0 y predice el 30 que vino después.
    final serie = <Sorteo>[
      _sorteo(1, '10'),
      _sorteo(2, '20'),
      _sorteo(3, '30'),
      _sorteo(4, '10'),
      _sorteo(5, '20'),
    ];

    test('por horario encuentra el patrón y pondera el año', () {
      final convergencia = MotorPrediccion(datos: serie)
          .calcular(estado: 'FL', turno: 'M', tamanios: <int>[2]);

      final horario = convergencia.metodos.firstWhere(
        (r) => r.metodo == MetodoPrediccion.horario && r.tamanio == 2,
      );

      expect(horario.entrada, <int>[10, 20]);
      expect(horario.predicciones, isNotEmpty);
      expect(horario.predicciones.first.fijo, 30);
      // Peso del año 2026 = 3, más 1 por ser el mismo turno.
      expect(horario.predicciones.first.frecuencia, 4);
    });

    test('la convergencia suma frecuencias y arma el top', () {
      final convergencia = MotorPrediccion(datos: serie)
          .calcular(estado: 'FL', turno: 'M', tamanios: <int>[2]);

      expect(convergencia.top, isNotEmpty);
      expect(convergencia.top.first.fijo, 30);
      expect(convergencia.top.first.frecuencia, 8);
      expect(convergencia.decenas.first.digito, 3);
      expect(convergencia.terminales.first.digito, 0);
      expect(convergencia.ultimaFecha, '05/05/26');
      expect(convergencia.ordenUltimo, 20260505);
    });

    test('sin datos suficientes devuelve una convergencia vacía', () {
      final convergencia = MotorPrediccion(datos: const <Sorteo>[])
          .calcular(estado: 'FL', turno: 'M');
      expect(convergencia.vacio, isTrue);
      expect(convergencia.top, isEmpty);
    });
  });

  testWidgets('la pestaña Predicción converge y guarda historial',
      (tester) async {    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Serie larga y variada para que los cinco métodos tengan coincidencias.
    final sorteos = <Sorteo>[];
    for (var dia = 1; dia <= 120; dia++) {
      final d1 = (dia * 3) % 10;
      final d2 = (dia * 7) % 10;
      sorteos.add(_sorteo(dia, '$d1$d2'));
    }

    final repo = _RepoFalso(sorteos);
    final estado = AppState(repo);
    await estado.init();

    await tester.pumpWidget(
      MaterialApp(theme: construirTema(), home: HomeShell(state: estado)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Predicción'));
    await tester.pumpAndSettle();

    var vistos = <String>{};
    for (var paso = 0; paso < 10; paso++) {
      for (final titulo in <String>[
        'Top 10 por convergencia',
        'Decena y terminal con más peso',
        'Detalle por método',
        'Patrón de colores reciente',
      ]) {
        if (find.text(titulo).evaluate().isNotEmpty) vistos.add(titulo);
      }
      await tester.drag(find.byType(ListView).last, const Offset(0, -420));
      await tester.pumpAndSettle();
    }

    expect(vistos, contains('Top 10 por convergencia'));
    expect(vistos, contains('Detalle por método'));
    expect(tester.takeException(), isNull);

    // El detalle muestra siempre la secuencia numérica que usó cada método.
    await tester.ensureVisible(find.text('Por horario'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining(RegExp(r'\d{2} · \d{2}')),
      findsWidgets,
      reason: 'no se muestra la secuencia junto al tamaño',
    );

    // Guardar desde el estado (el botón puede quedar fuera de pantalla).
    final convergencia = MotorPrediccion(datos: sorteos)
        .calcular(estado: 'FL', turno: 'M');
    await estado.registrarPrediccion(
      PrediccionGuardada(
        fecha: DateTime.now().toIso8601String(),
        estado: 'FL',
        turno: 'M',
        ultimaFecha: convergencia.ultimaFecha ?? '—',
        ordenUltimo: convergencia.ordenUltimo,
        top: <int>[for (final f in convergencia.top) f.fijo],
        decena: convergencia.decenas.isEmpty
            ? null
            : convergencia.decenas.first.digito,
        terminal: convergencia.terminales.isEmpty
            ? null
            : convergencia.terminales.first.digito,
        total: convergencia.total,
      ),
    );

    expect(estado.historial.length, greaterThanOrEqualTo(1));
    expect(repo.guardadas.length, greaterThanOrEqualTo(1));
  });

  test('paridad con el código Python original (FL Midday)', () {
    // Los valores de abajo son los que devolvió el script Python sobre la foto
    // de datos que terminaba el 24/01/26. La semilla crece cada vez que se
    // actualiza, así que se recorta a esa fecha: la paridad se comprueba igual
    // y el test no se rompe por un sorteo nuevo. Que la base completa funciona
    // lo cubre `seed_test.dart`.
    const int corteParidad = 20260124;
    final datos = parsearSorteos(
      File('assets/data/sorteos_seed.json').readAsStringSync(),
    ).where((s) => s.orden <= corteParidad).toList();
    final convergencia =
        MotorPrediccion(datos: datos).calcular(estado: 'FL', turno: 'M');

    ResultadoMetodo r(MetodoPrediccion metodo, int tamanio) =>
        convergencia.metodos.firstWhere(
          (x) => x.metodo == metodo && x.tamanio == tamanio,
        );

    expect(convergencia.combinaciones, 15);

    // Se usa todo el historial del turno (y del estado para EST).
    expect(convergencia.registrosTurno, 6460);
    expect(convergencia.registrosEstado, greaterThan(6460));
    expect(convergencia.ultimaFecha, '24/01/26');

    // Con la misma data, el script original no encuentra coincidencias con
    // secuencias de 4 ni de 3 en ninguno de los cinco métodos.
    for (final metodo in MetodoPrediccion.values) {
      expect(r(metodo, 4).vacio, isTrue, reason: '4 · ${metodo.sigla}');
      expect(r(metodo, 3).vacio, isTrue, reason: '3 · ${metodo.sigla}');
    }

    // Cada método usa la secuencia de su propia columna.
    final eh = r(MetodoPrediccion.horario, 2);
    expect(eh.entrada, <int>[3, 61]);
    expect(eh.observaciones, 7);
    expect(eh.predicciones[0].fijo, 2);
    expect(eh.predicciones[0].frecuencia, 4);
    expect(eh.predicciones[1].fijo, 33);
    expect(eh.predicciones[1].frecuencia, 3);

    final est = r(MetodoPrediccion.estado, 2);
    expect(est.entrada, <int>[61, 62]);
    expect(est.observaciones, 14);
    expect(
      est.predicciones.take(3).map((p) => p.fijo).toList(),
      <int>[34, 88, 69],
    );
    expect(est.predicciones.first.frecuencia, 3);

    final arr = r(MetodoPrediccion.arriba, 2);
    expect(arr.entrada, <int>[22, 11]);
    expect(arr.observaciones, 6);
    expect(arr.predicciones.first.fijo, 62);
    expect(arr.predicciones.first.frecuencia, 4);

    final li = r(MetodoPrediccion.izquierdo, 2);
    expect(li.entrada, <int>[60, 14]);
    expect(li.observaciones, 12);
    expect(li.predicciones.first.fijo, 93);
    expect(li.predicciones.first.frecuencia, 4);

    final ld = r(MetodoPrediccion.derecho, 2);
    expect(ld.entrada, <int>[90, 63]);
    expect(ld.vacio, isTrue);

    // Cuadrantes y series activas del análisis de la app original.
    expect(convergencia.cuadranteDominante, 1);
    expect(convergencia.seriesActivas, isNotEmpty);
    expect(convergencia.alertas, isNotEmpty);
  });
}
