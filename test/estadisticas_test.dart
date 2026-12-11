import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/estadisticas.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/home_shell.dart';
import 'package:vtablasppl/ui/theme.dart';

Sorteo _sorteo(int dia, String numeros) => Sorteo(
      date: '${dia.toString().padLeft(2, '0')}/05/26',
      state: 'FL',
      draw: 'M',
      numbers: numeros,
      fijos: <String>[
        '${numeros.split('-')[1]}${numeros.split('-')[2]}',
        '${numeros.split('-')[2]}${numeros.split('-')[1]}',
      ],
    );

/// Serie corta y conocida: 4 dobles de 10 sorteos.
List<Sorteo> _serie() => <Sorteo>[
      _sorteo(1, '1-2-2'), // doble 22
      _sorteo(2, '0-0-0'), // doble 00
      _sorteo(3, '3-4-5'),
      _sorteo(4, '6-6-1'),
      _sorteo(5, '1-1-1'), // doble 11
      _sorteo(6, '2-3-4'),
      _sorteo(7, '9-8-7'),
      _sorteo(8, '5-5-2'),
      _sorteo(9, '4-4-4'), // doble 44
      _sorteo(10, '7-0-7'),
    ];

class _RepoFalso extends Repositorio {
  _RepoFalso(this.sorteos);
  final List<Sorteo> sorteos;

  @override
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async =>
      sorteos;

  @override
  Future<List<ReglaColor>> cargarReglas() async => <ReglaColor>[];

  @override
  Future<void> guardarDatos(List<Sorteo> datos) async {}

  @override
  Future<void> guardarReglas(List<ReglaColor> reglas) async {}
  @override
  Future<List<PrediccionGuardada>> cargarHistorial() async =>
      <PrediccionGuardada>[];

  @override
  Future<void> guardarHistorial(List<PrediccionGuardada> historial) async {}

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
  group('AnalisisEstadistico', () {
    final analisis = AnalisisEstadistico.calcular(_serie());

    test('cuenta los sorteos y el rango de fechas', () {
      expect(analisis.total, 10);
      expect(analisis.primeraFecha, '01/05/26');
      expect(analisis.ultimaFecha, '10/05/26');
      expect(analisis.vacio, isFalse);
    });

    test('dobles en general: total, atraso y saltos', () {
      final dobles = analisis.doblesGeneral;
      expect(dobles.totalDobles, 4);
      expect(dobles.porcentajeReal, 40);
      expect(dobles.ultimoDoble, 44);
      expect(dobles.atraso, 1);
      expect(dobles.skipMaximo, 4);
      expect(dobles.skipPromedio, closeTo(2.67, 0.01));
      expect(dobles.estado, EstadoFfg.normal);
    });

    test('fijos: 100 posiciones y topes ordenados', () {
      expect(analisis.fijos.length, 100);
      expect(analisis.topPuntaje.length, 10);
      expect(analisis.topFrecuentes.length, 20);

      for (var i = 1; i < analisis.topPuntaje.length; i++) {
        expect(
          analisis.topPuntaje[i].puntaje,
          lessThanOrEqualTo(analisis.topPuntaje[i - 1].puntaje),
        );
      }
      for (var i = 1; i < analisis.topFrecuentes.length; i++) {
        expect(
          analisis.topFrecuentes[i].veces,
          lessThanOrEqualTo(analisis.topFrecuentes[i - 1].veces),
        );
      }
    });

    test('un fijo concreto tiene sus veces y su atraso', () {
      final fijo22 = analisis.fijos.firstWhere((f) => f.fijo == 22);
      expect(fijo22.veces, 1);
      expect(fijo22.atraso, 9);
      expect(fijo22.esDoble, isTrue);
      // DC = 1 - 0.99^9 = 8.65 %
      expect(fijo22.dc, closeTo(8.65, 0.05));
    });

    test('posiciones: centena, decena y terminal', () {
      expect(analisis.centenas.length, 10);
      expect(analisis.decenas.length, 10);
      expect(analisis.terminales.length, 10);

      final decenaDos = analisis.decenas.firstWhere((p) => p.digito == 2);
      expect(decenaDos.veces, 1);
      expect(decenaDos.atraso, 9);

      final terminalDos = analisis.terminales.firstWhere((p) => p.digito == 2);
      expect(terminalDos.veces, 2); // 1-2-2 y 5-5-2
      expect(terminalDos.atraso, 2);
    });

    test('dígitos: cuentan decena o terminal', () {
      expect(analisis.digitos.length, 10);
      final uno = analisis.digitos.firstWhere((d) => d.digito == 1);
      // 6-6-1 y 1-1-1 (la secuencia es binaria: cuenta sorteos, no posiciones)
      expect(uno.veces, 2);
      expect(uno.porcentajeReal, 20);
      expect(uno.estado, EstadoDigito.caliente);
    });

    test('sin datos devuelve un análisis vacío', () {
      final vacio = AnalisisEstadistico.calcular(const <Sorteo>[]);
      expect(vacio.vacio, isTrue);
      expect(vacio.doblesGeneral.totalDobles, 0);
      expect(vacio.fijos, isEmpty);
    });
  });

  testWidgets('la pestaña Análisis muestra las secciones', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = AppState(_RepoFalso(_serie()));
    await estado.init();
    await tester.pumpWidget(
      MaterialApp(theme: construirTema(), home: HomeShell(state: estado)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Análisis'));
    await tester.pumpAndSettle();

    const titulos = <String>[
      'Dobles en general (conjunto)',
      'Puntaje FFG · Top 10 fijos',
      'Top 20 frecuentes',
      'Análisis de dígitos (decena o terminal)',
      'Dobles individuales',
      'Análisis por posición',
      'Fijos críticos (DC ≥ 50%)',
    ];
    const columnas = <String>['Frec', 'Atr.', 'Máx', 'Med.', 'DC', 'Estado'];

    // La lista es perezosa: se recorre y se van recogiendo títulos y columnas.
    final vistosTitulos = <String>{};
    final vistasColumnas = <String>{};
    for (var paso = 0; paso < 12; paso++) {
      for (final titulo in titulos) {
        if (find.text(titulo).evaluate().isNotEmpty) vistosTitulos.add(titulo);
      }
      for (final columna in columnas) {
        if (find.text(columna).evaluate().isNotEmpty) {
          vistasColumnas.add(columna);
        }
      }
      await tester.drag(find.byType(ListView).last, const Offset(0, -420));
      await tester.pumpAndSettle();
    }

    expect(vistosTitulos, containsAll(titulos));
    expect(vistasColumnas, containsAll(columnas));
    expect(tester.takeException(), isNull);
  });
}
