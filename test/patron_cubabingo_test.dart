// Dibujando desde Cubabingo, la ventana de resultados se muestra en la misma
// rejilla: días en filas, meses y turnos en columnas. La tarjeta del entorno es
// de la vista por turnos y ahí no aparece.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/patron_resultados_page.dart';
import 'package:vtablasppl/ui/theme.dart';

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

/// Cambia el fijo de un sorteo que ya está en la lista.
void _poner(List<Sorteo> datos, DateTime fecha, String turno, String fijo) {
  final orden = fecha.year * 10000 + fecha.month * 100 + fecha.day;
  for (var i = 0; i < datos.length; i++) {
    if (datos[i].orden != orden || datos[i].draw != turno) continue;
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

/// Todos los días de enero y febrero de 2026 con los dos turnos de Florida.
List<Sorteo> _serie() {
  final salida = <Sorteo>[];
  for (var mes = 1; mes <= 2; mes++) {
    final dias = DateTime(2026, mes + 1, 0).day;
    for (var dia = 1; dia <= dias; dia++) {
      for (final turno in <String>['M', 'E']) {
        salida.add(
          Sorteo(
            date: '${dia.toString().padLeft(2, '0')}/'
                '${mes.toString().padLeft(2, '0')}/26',
            state: 'FL',
            draw: turno,
            numbers: '0-0-0',
            fijos: <String>['${dia % 10}${mes % 10}'],
          ),
        );
      }
    }
  }
  // El dibujo: 15 el 05/01 a la mañana y 71 el 07/01 a la tarde, con la
  // casilla objetivo del 11/01. Se repite igual en febrero.
  _poner(salida, DateTime(2026, 1, 5), 'M', '15');
  _poner(salida, DateTime(2026, 1, 7), 'E', '71');
  _poner(salida, DateTime(2026, 1, 11), 'E', '11');
  _poner(salida, DateTime(2026, 2, 5), 'M', '15');
  _poner(salida, DateTime(2026, 2, 7), 'E', '71');
  _poner(salida, DateTime(2026, 2, 11), 'E', '44');
  return salida;
}

void main() {
  testWidgets('desde Cubabingo la ventana usa la rejilla de Cubabingo',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final datos = _serie();
    final estado = AppState(_RepoFalso(datos));
    await estado.init();

    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: const <CeldaOrigen>[
        CeldaOrigen(orden: 20260105, turno: 'M', fijo: '15'),
        CeldaOrigen(orden: 20260107, turno: 'E', fijo: '71'),
      ],
      objetivo: const CeldaOrigen(orden: 20260111, turno: 'E', fijo: '11'),
    )!;

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        home: PatronResultadosPage(
          state: estado,
          patron: patron,
          indices: indicesDe(datos),
          vista: 0,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RejillaCubabingo), findsWidgets);
    expect(find.byType(RejillaPatron), findsNothing);

    // La cabecera de Cubabingo: el mes arriba y los turnos debajo.
    expect(find.text('ENE'), findsWidgets);
    expect(find.text('Día'), findsWidgets);
    expect(find.text('Tarde'), findsWidgets);

    // La tarjeta de objetivos sí; la del entorno es de la vista por turnos.
    expect(find.text('Objetivos'), findsOneWidget);
    expect(find.text('Entorno del dibujo'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desde la vista por turnos sigue la rejilla de semanas',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final datos = _serie();
    final estado = AppState(_RepoFalso(datos));
    await estado.init();

    final patron = PatronTabla.construir(
      estado: 'FL',
      elegidas: const <CeldaOrigen>[
        CeldaOrigen(orden: 20260105, turno: 'M', fijo: '15'),
        CeldaOrigen(orden: 20260107, turno: 'E', fijo: '71'),
      ],
    )!;

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        home: PatronResultadosPage(
          state: estado,
          patron: patron,
          indices: indicesDe(datos),
          vista: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RejillaPatron), findsWidgets);
    expect(find.byType(RejillaCubabingo), findsNothing);
    expect(find.text('Entorno del dibujo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
