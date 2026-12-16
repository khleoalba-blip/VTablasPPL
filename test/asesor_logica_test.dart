// El asesor de jugadas: estudio por consenso y plan con la cuenta exacta.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/asesor.dart';
import 'package:vtablasppl/logic/plan.dart';
import 'package:vtablasppl/models/sorteo.dart';

/// 800 sorteos con sesgo de decena y de terminal, para que las fuentes tengan
/// algo que decir.
List<Sorteo> _serie() {
  final salida = <Sorteo>[];
  for (var i = 0; i < 800; i++) {
    final decena = i % 3 == 0 ? 3 : (i % 9);
    final terminal = (i * 3) % 10;
    final fijo = '$decena$terminal';
    salida.add(
      Sorteo(
        date: '${(i % 28 + 1).toString().padLeft(2, '0')}/'
            '${(i % 12 + 1).toString().padLeft(2, '0')}/26',
        state: 'FL',
        draw: 'M',
        numbers: '${decena + 1}-${terminal + 1}-0',
        fijos: <String>[fijo, '${terminal}${decena}'],
      ),
    );
  }
  return salida;
}

void main() {
  test('las fuentes están declaradas una sola vez', () {
    final nombres = <String>{for (final f in FuenteAsesor.todas) f.nombre};
    expect(nombres.length, FuenteAsesor.todas.length);
    expect(FuenteAsesor.todas.length, greaterThanOrEqualTo(11));
  });

  test('el estudio ordena por consenso y corta sin pasarse', () {
    final asesor = asesorar(
      datos: _serie(),
      estado: 'FL',
      turno: 'M',
    );

    expect(asesor.vacio, isFalse);
    expect(asesor.totalSorteos, 800);
    expect(asesor.fuentes, greaterThanOrEqualTo(8));
    expect(asesor.ranking.length, 100);
    expect(asesor.consenso, greaterThanOrEqualTo(3));
    expect(asesor.confianza, inInclusiveRange(0, 1));
    expect(asesor.corte, inInclusiveRange(1, 12));
    expect(asesor.recomendados.length, asesor.corte);

    // Nadie con menos fuentes puede ir delante de alguien con más.
    for (var i = 1; i < asesor.ranking.length; i++) {
      expect(
        asesor.ranking[i - 1].fuentes,
        greaterThanOrEqualTo(asesor.ranking[i].fuentes),
      );
    }

    // El primero trae al menos una razón por fuente.
    expect(asesor.top.first.razones, isNotEmpty);
    expect(asesor.top.first.etiqueta.length, 2);
  });

  test('con pocos datos no hay estudio', () {
    final asesor = asesorar(
      datos: _serie().take(120).toList(),
      estado: 'FL',
      turno: 'M',
    );
    expect(asesor.vacio, isTrue);
    expect(planDeJugada(asesor: asesor, capital: 100, meta: 1000, pago: 80)
        .sinJugada, isTrue);
  });

  test('el plan cubre lo que pide la cuenta y reparte el capital', () {
    final asesor = asesorar(datos: _serie(), estado: 'FL', turno: 'M');
    final plan = planDeJugada(asesor: asesor, capital: 100, meta: 1000, pago: 80);

    final techo = techoParaMeta(capital: 100, meta: 1000, pago: 80);
    expect(plan.sinJugada, isFalse);
    expect(plan.fijos.length, techo.fijos);
    expect(plan.fijos.toSet().length, plan.fijos.length,
        reason: 'no se repite un fijo');
    expect(plan.porFijo * plan.fijos.length, closeTo(100, 0.0001));
    expect(plan.premio, closeTo(plan.porFijo * 80, 0.0001));
    expect(plan.probabilidad, closeTo(techo.probabilidad, 0.0001));
    expect(plan.cota, closeTo(10, 0.0001));

    // Los fijos elegidos son los primeros del estudio.
    for (var i = 0; i < plan.fijos.length; i++) {
      expect(plan.fijos[i], asesor.ranking[i].fijo);
    }
  });

  test('si el capital ya llegó a la meta no hay jugada', () {
    final asesor = asesorar(datos: _serie(), estado: 'FL', turno: 'M');
    final plan = planDeJugada(asesor: asesor, capital: 1000, meta: 1000, pago: 80);
    expect(plan.sinJugada, isTrue);
    expect(plan.fijos, isEmpty);
  });

  test('sin convergencia externa el estudio la calcula igual', () {
    final asesor = asesorar(
      datos: _serie(),
      estado: 'FL',
      turno: 'M',
      secuencia1: true,
    );
    expect(asesor.vacio, isFalse);
    expect(asesor.detalleFuentes.any((f) => f.startsWith('Convergencia')),
        isTrue);
  });
}
