// La rejilla en modo patrón: selección legible sobre fondo oscuro, objetivo
// ámbar y pulsación larga.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/tabla_model.dart';
import 'package:vtablasppl/ui/widgets/tabla_grid.dart';

/// Una fila con dos casillas: una clara y una oscura.
TablaExportable _tabla() => const TablaExportable(
      titulo: 'prueba',
      anchos: <double>[40, 40],
      altoFila: 24,
      filas: <List<CeldaTabla>>[
        <CeldaTabla>[
          CeldaTabla(
            texto: '07',
            fondo: Color(0xFFF1F5F9),
            clave: '20260105|M',
          ),
          CeldaTabla(
            texto: '23',
            fondo: Color(0xFF111827),
            clave: '20260105|E',
          ),
        ],
      ],
    );

/// El borde de la primera caja de la casilla.
Color? _borde(WidgetTester tester, String clave) {
  final caja = tester.widget<Container>(
    find
        .descendant(
          of: find.byKey(ValueKey<String>('patron-$clave')),
          matching: find.byType(Container),
        )
        .first,
  );
  final decoracion = caja.decoration! as BoxDecoration;
  final borde = decoracion.border;
  return borde is Border ? borde.top.color : null;
}

Future<void> _pintar(
  WidgetTester tester, {
  Set<String> seleccion = const <String>{},
  String? objetivo,
  ValueChanged<String>? onLarga,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TablaGrid(
          tabla: _tabla(),
          zoom: 1,
          modoPatron: true,
          seleccion: seleccion,
          objetivo: objetivo,
          onCelda: (_) {},
          onCeldaLarga: onLarga,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('la casilla elegida se marca con un color que contrasta',
      (tester) async {
    await _pintar(tester, seleccion: <String>{'20260105|M', '20260105|E'});

    expect(_borde(tester, '20260105|M'), const Color(0xFF0E63C4));
    expect(_borde(tester, '20260105|E'), const Color(0xFF7DD3FC));
  });

  testWidgets('el objetivo se marca en ámbar y gana sobre la selección',
      (tester) async {
    await _pintar(tester, objetivo: '20260105|E');

    expect(_borde(tester, '20260105|E'), const Color(0xFFF59E0B));
    expect(_borde(tester, '20260105|M'), isNot(const Color(0xFFF59E0B)));
  });

  testWidgets('la pulsación larga avisa con la clave de la casilla',
      (tester) async {
    final tocadas = <String>[];
    await _pintar(tester, onLarga: tocadas.add);

    await tester.longPress(find.byKey(const ValueKey<String>('patron-20260105|E')));
    await tester.pumpAndSettle();

    expect(tocadas, <String>['20260105|E']);
  });

  testWidgets('sin modo patrón tocar no hace nada y la pulsación larga pide '
      'el color de la casilla', (tester) async {
    final tocadas = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TablaGrid(
            tabla: _tabla(),
            zoom: 1,
            onCelda: tocadas.add,
            onCeldaLarga: tocadas.add,
          ),
        ),
      ),
    );
    await tester.tap(find.text('07'));
    await tester.pumpAndSettle();

    // Tocar no elige la casilla: eso es solo del modo patrón.
    expect(tocadas, isEmpty);
    expect(find.byKey(const ValueKey<String>('patron-20260105|M')), findsNothing);

    // Mantener pulsada la casilla avisa para abrir el menú de color.
    await tester.longPress(
      find.byKey(const ValueKey<String>('color-20260105|M')),
    );
    await tester.pumpAndSettle();
    expect(tocadas, <String>['20260105|M']);
  });
}
