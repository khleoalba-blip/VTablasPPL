// El asesor estudia con todas las herramientas y propone jugadas. Además, los
// campos de capital y meta se pueden vaciar y volver a escribir: antes la
// tarjeta se reemplazaba por un texto y había que reiniciar la app.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';
import 'package:vtablasppl/ui/prediccion_page.dart';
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

/// 400 sorteos con una serie razonable para que el estudio tenga con qué.
List<Sorteo> _datos() {
  final salida = <Sorteo>[];
  for (var i = 0; i < 400; i++) {
    final a = (i * 3 + 1) % 10;
    final b = (i * 7 + 2) % 10;
    salida.add(
      Sorteo(
        date: '${(i % 28 + 1).toString().padLeft(2, '0')}/'
            '${(i % 12 + 1).toString().padLeft(2, '0')}/26',
        state: 'FL',
        draw: 'M',
        numbers: '$a-$b-${(i * 5) % 10}',
        fijos: <String>['$a$b', '$b$a'],
      ),
    );
  }
  return salida;
}

void main() {
  testWidgets('el asesor propone jugadas y los campos se pueden reescribir',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final estado = AppState(_RepoFalso(_datos()));
    await estado.init();
    await tester.pumpWidget(
      MaterialApp(theme: construirTema(), home: Scaffold(body: PrediccionPage(state: estado))),
    );
    await tester.pumpAndSettle();

    // La jugada principal ya no vive en la tarjeta del sorteo: se guarda con la
    // predicción y aparece en la tarjeta del historial.
    expect(find.text('Jugada principal'), findsNothing);

    // La tarjeta del asesor, con los campos, queda más abajo.
    await tester.dragUntilVisible(
      find.text('Jugada recomendada'),
      find.byType(ListView),
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jugada recomendada'), findsOneWidget);
    expect(find.textContaining('Fijos incluidos en el corte'), findsOneWidget);
    expect(find.textContaining('El asesor mira todo'), findsOneWidget);

    // Vaciar el capital no hace desaparecer el campo.
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.textContaining('Poné un capital'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '250');
    await tester.pumpAndSettle();
    expect(find.textContaining('250'), findsWidgets);

    // Con la meta igual al capital avisa, pero deja seguir escribiendo.
    await tester.enterText(find.byType(TextField).at(1), '250');
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.textContaining('ya llegaste a la meta'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), '2500');
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.textContaining('La cuenta pide'),
      find.byType(ListView),
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('La cuenta pide'), findsOneWidget);

    // La jugada concreta: los fijos que entran y cuánto va en cada uno.
    await tester.dragUntilVisible(
      find.text('Jugada del asesor'),
      find.byType(ListView),
      const Offset(0, -240),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jugada del asesor'), findsOneWidget);
    expect(find.textContaining('fijos con tres familias'), findsOneWidget);
  });
}
