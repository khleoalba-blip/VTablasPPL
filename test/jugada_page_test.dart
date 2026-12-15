import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/jugada_page.dart';
import 'package:vtablasppl/ui/theme.dart';

class _RepoFalso extends Repositorio {
  _RepoFalso(this.sorteos);

  final List<Sorteo> sorteos;
  PagoBanca? guardado;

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
  Future<PagoBanca?> cargarPago() async => guardado;

  @override
  Future<void> guardarPago(PagoBanca pago) async {
    guardado = pago;
  }
}

List<Sorteo> _datos() {
  final salida = <Sorteo>[];
  for (var dia = 1; dia <= 28; dia++) {
    for (final estado in <String>['FL', 'GA']) {
      for (final turno in (estado == 'FL' ? <String>['M', 'E'] : <String>['M'])) {
        salida.add(
          Sorteo(
            date: '${dia.toString().padLeft(2, '0')}/03/26',
            state: estado,
            draw: turno,
            numbers: '2-3-1',
            fijos: const <String>['23', '32'],
          ),
        );
      }
    }
  }
  return salida;
}

void main() {


  testWidgets('la pantalla de jugada muestra el ROI y avisa de la centena',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = AppState(_RepoFalso(_datos()));
    await estado.init();

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        home: Scaffold(body: JugadaPage(state: estado)),
      ),
    );
    await tester.pumpAndSettle();

    // El titular: con pago 80 se pierde 20 % por peso.
    expect(
      find.textContaining('por cada peso jugado al fijo'),
      findsOneWidget,
    );
    expect(find.textContaining('−20.0 %'), findsWidgets);
    expect(find.textContaining('Máx. rentable'), findsOneWidget);

    // Bajar de precio el pago tiene que empeorar el ROI en la pantalla.
    await tester.enterText(find.byType(TextField).first, '90');
    await tester.pumpAndSettle();
    expect(find.textContaining('−10.0 %'), findsWidgets);

    // Y volver a 80 lo restaura.
    await tester.enterText(find.byType(TextField).first, '80');
    await tester.pumpAndSettle();
    expect(find.textContaining('−20.0 %'), findsWidgets);

    // Sin desbordes ni excepciones de layout al recorrer la página.
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();

    expect(find.textContaining('Reglas que se sostienen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la auditoría del turno corre y no encuentra sesgo',
      (tester) async {
    tester.view.physicalSize = const Size(412, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = AppState(_RepoFalso(_datos()));
    await estado.init();

    await tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        home: Scaffold(body: JugadaPage(state: estado)),
      ),
    );
    await tester.pumpAndSettle();

    final boton = find.text('Auditar este turno');
    await tester.scrollUntilVisible(
      boton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // Con pocos sorteos la prueba no puede concluir: debe decirlo, no inventar.
    expect(find.textContaining('No hay datos suficientes'), findsOneWidget);
  });
}
