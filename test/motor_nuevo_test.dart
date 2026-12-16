import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/logic/auditoria.dart';
import 'package:vtablasppl/logic/backtest.dart';
import 'package:vtablasppl/logic/economia.dart';

/// Comprobaciones de la aritmética del juego y de la auditoría estadística.
///
/// Lo importante aquí no es que el código corra, sino que las cuentas cierren:
/// un ROI mal calculado hace que el jugador apueste creyendo que tiene ventaja.
void main() {
  group('motor económico', () {
    test('el ROI depende solo del pago, no de cuántos fijos se jueguen', () {
      for (final n in <int>[1, 2, 5, 10, 25, 40, 100]) {
        final jugada = Jugada(fijos: n, montoPorFijo: 10, pago: 80);
        expect(jugada.roi * 100, closeTo(-20, 1e-9),
            reason: 'con $n fijos el ROI debe seguir siendo -20 %');
      }
    });

    test('pago 80 sobre 100 casillas son exactamente -20 %', () {
      const pago = PagoBanca();
      expect(pago.roiFijo * 100, closeTo(-20, 1e-9));
      expect(pago.umbralFijo, closeTo(0.0125, 1e-12));
    });

    test('la centena con pago 400 pierde 60 %', () {
      const pago = PagoBanca();
      expect(pago.roiCentena * 100, closeTo(-60, 1e-9));
    });

    test('la esperanza de la jugada coincide con n·m·(p/100 − 1)', () {
      final jugada = Jugada(fijos: 10, montoPorFijo: 5, pago: 80);
      // 10 fijos × 5 = 50 de costo; esperanza = 50 · (0,8 − 1) = −10.
      expect(jugada.costo, 50);
      expect(jugada.esperanza, closeTo(-10, 1e-9));
      expect(jugada.premio, 400);
      expect(jugada.netoSiPega, 350);
    });

    test('con 80 fijos pegar apenas cubre el costo', () {
      final jugada = Jugada(fijos: 80, montoPorFijo: 1, pago: 80);
      expect(jugada.netoSiPega, 0);
      expect(jugada.roi * 100, closeTo(-20, 1e-9));
    });

    test('la tabla de cobertura respeta el presupuesto', () {
      final filas = tablaCobertura(presupuesto: 1000, pago: 80);
      expect(filas.length, 100);
      for (final fila in filas) {
        final costo = fila.fijos * fila.montoPorFijo;
        expect(costo, closeTo(1000, 1e-6));
      }
      // 1 fijo con 1000: pega 80.000 y deja 79.000 de ganancia.
      expect(filas.first.netoSiPega, closeTo(79000, 1e-6));
      // 100 fijos con 10 cada uno: pega 800 y pierde 200.
      expect(filas.last.netoSiPega, closeTo(-200, 1e-6));
    });

    test('el plan avisa cuando la cobertura no cubre el costo', () {
      const pago = PagoBanca();
      final malo = armarPlan(fijos: 90, presupuesto: 900, pago: pago);
      expect(malo.avisos, isNotEmpty);
      expect(malo.netoSiPega, lessThan(0));

      final bueno = armarPlan(fijos: 10, presupuesto: 900, pago: pago);
      expect(bueno.avisos, isEmpty);
      expect(bueno.netoSiPega, greaterThan(0));
    });

    test('la centena siempre trae aviso, aunque el plan sea chico', () {
      final plan = armarPlan(
        fijos: 1,
        presupuesto: 100,
        pago: const PagoBanca(),
        esCentena: true,
      );
      expect(plan.avisos.any((a) => a.contains('centena')), isTrue);
      expect(plan.roi, closeTo(-60, 1e-9));
    });

    test('comparar tipos deja la centena al final', () {
      final filas = compararTipos(pago: const PagoBanca(), monto: 1);
      expect(filas.length, TipoJugada.values.length);
      expect(filas.last.tipo, TipoJugada.centena);
      expect(filas.last.roi, closeTo(-60, 1e-9));
      // Todas las jugadas de fijo comparten ROI: −20 %.
      for (final fila in filas.where((f) => !f.tipo.esCentena)) {
        expect(fila.roi, closeTo(-20, 1e-9));
      }
    });

    test('la simulación de banca pierde en casi todas las corridas', () {
      final resultado = simularBanca(
        bancaInicial: 1000,
        montoPorFijo: 10,
        fijos: 10,
        sorteos: 200,
        pago: 80,
        repeticiones: 400,
        semilla: 7,
      );
      // Con 100 de costo por sorteo y −20 % por peso, la banca de 1000 no
      // llega a 200 sorteos en la gran mayoría de los casos.
      expect(resultado.probRuina, greaterThan(0.5));
      expect(resultado.medianaFinal, lessThan(1000));
    });

    test('la simulación es reproducible con la misma semilla', () {
      ResultadoSimulacion correr() => simularBanca(
            bancaInicial: 500,
            montoPorFijo: 5,
            fijos: 4,
            sorteos: 50,
            pago: 80,
            repeticiones: 100,
            semilla: 12345,
          );
      final a = correr();
      final b = correr();
      expect(a.mediaFinal, b.mediaFinal);
      expect(a.probRuina, b.probRuina);
    });

    test('un pago de 100 deja la esperanza en cero', () {
      final jugada = Jugada(fijos: 10, montoPorFijo: 1, pago: 100);
      expect(jugada.roi, closeTo(0, 1e-12));
      expect(jugada.esperanza, closeTo(0, 1e-12));
    });

    test('los sorteos esperados de banca escalan con el colchón', () {
      final corto = sorteosEsperadosDeBanca(
        bancaInicial: 100,
        montoPorFijo: 10,
        fijos: 10,
        pago: 80,
      );
      final largo = sorteosEsperadosDeBanca(
        bancaInicial: 1000,
        montoPorFijo: 10,
        fijos: 10,
        pago: 80,
      );
      // 100 de banca con 20 de pérdida esperada por sorteo: 5 sorteos.
      expect(corto, closeTo(5, 1e-9));
      expect(largo, closeTo(50, 1e-9));
    });
  });

  group('funciones especiales', () {
    test('chi2PValor coincide con valores de tabla', () {
      // Valores críticos conocidos al 5 %.
      expect(chi2PValor(3.841, 1), closeTo(0.05, 0.001));
      expect(chi2PValor(16.919, 9), closeTo(0.05, 0.001));
      expect(chi2PValor(123.225, 99), closeTo(0.05, 0.001));
      expect(chi2PValor(0, 10), closeTo(1, 1e-9));
    });

    test('el p-valor binomial es exacto en casos chicos', () {
      // 10 lanzamientos, 10 caras con p=0,5: p = 2·(1/1024).
      expect(pValorBinomial(10, 10, 0.5), closeTo(2 / 1024, 1e-9));
      // El caso central debe dar 1.
      expect(pValorBinomial(5, 10, 0.5), closeTo(1, 1e-6));
    });

    test('pValorTasa elige la vía exacta o normal sin romperse', () {
      expect(pValorTasa(10, 10, 0.5), closeTo(2 / 1024, 1e-9));
      // 2 % observado contra 1 % esperado en 60.000 sorteos: señal clarísima.
      expect(pValorTasa(1200, 60000, 0.01), lessThan(0.001));
      // Exactamente en el valor esperado el p-valor es 1.
      expect(pValorTasa(600, 60000, 0.01), greaterThan(0.9));
    });

    test('la normal acumulada acierta en los puntos de tabla', () {
      expect(normalAcumulada(0), closeTo(0.5, 1e-6));
      expect(normalAcumulada(1.96), closeTo(0.975, 1e-4));
      expect(normalAcumulada(-1.96), closeTo(0.025, 1e-4));
      expect(normalAcumulada(2.576), closeTo(0.995, 1e-4));
    });

    test('zDeTasa es cero en el valor esperado', () {
      expect(zDeTasa(1000, 100000, 0.01), closeTo(0, 1e-9));
      expect(zDeTasa(1030, 100000, 0.01), greaterThan(0));
      expect(zDeTasa(970, 100000, 0.01), lessThan(0));
    });
  });

  group('auditoría con datos reales', () {
    final datos = parsearSorteos(
      File('assets/data/sorteos_seed.json').readAsStringSync(),
    );
    final series = construirSeries(datos);
    final fl = series.firstWhere((s) => s.estado == 'FL' && s.turno == 'E');

    test('la serie de Florida evening tiene el histórico completo', () {
      expect(fl.longitud, greaterThan(13000));
      expect(fl.fijos.every((f) => f >= 0 && f < 100), isTrue);
    });

    test('uniformidad del fijo: no se rechaza la urna justa', () {
      final prueba = pruebaUniformidad(
        nombre: 'FL_E fijo',
        valores: fl.fijos,
        casillas: 100,
      );
      expect(prueba.concluyente, isTrue);
      expect(prueba.p, greaterThan(0.01),
          reason: 'un p-valor menor sería un hallazgo, no lo esperado');
      expect(prueba.gl, 99);
    });

    test('memoria del sorteo: la prueba es concluyente y no hay señal', () {
      final prueba = pruebaMemoria(
        nombre: 'FL_E decena',
        valores: <int>[for (final f in fl.fijos) f ~/ 10],
      );
      expect(prueba.concluyente, isTrue);
      expect(prueba.p, greaterThan(0.01));
      expect(prueba.haySenal, isFalse);
    });

    test('la batería completa no encuentra sesgo explotable', () {
      final resumen = auditarSerie(
        etiqueta: 'FL_E',
        fijos: fl.fijos,
        centenas: <int>[for (final f in fl.fijos) f % 10],
      );
      expect(resumen.pruebas.length, 7);
      expect(resumen.pruebasValidas, greaterThanOrEqualTo(6));
      expect(resumen.sinSesgoDemostrable, isTrue,
          reason: 'el histórico no debe mostrar sesgo con Bonferroni');
      expect(resumen.ventajaMinima, closeTo(0.0125, 1e-12));
    });

    test('con pocos sorteos la auditoría no concluye', () {
      final resumen = auditarSerie(
        etiqueta: 'corta',
        fijos: <int>[for (var i = 0; i < 30; i++) (i * 7) % 100],
      );
      expect(resumen.pruebasValidas, lessThan(2));
      expect(resumen.sinSesgoDemostrable, isFalse,
          reason: 'sin datos no se puede afirmar que el sorteo sea justo');
      expect(resumen.veredicto, contains('datos'));
    });
  });

  group('backtest walk-forward', () {
    final datos = parsearSorteos(
      File('assets/data/sorteos_seed.json').readAsStringSync(),
    );

    test('la predicción en un corte no usa datos del futuro', () {
      // Serie sintética: el corte 40 no puede conocer lo que pasó después.
      final serie = SerieFijos(
        estado: 'XX',
        turno: 'M',
        fijos: <int>[for (var i = 0; i < 200; i++) (i * 37) % 100],
        anios: <int>[for (var i = 0; i < 200; i++) 2020 + i ~/ 100],
        ordenes: <int>[for (var i = 0; i < 200; i++) 20200101 + i],
        turnos: <String>[for (var i = 0; i < 200; i++) 'M'],
      );
      final indice = IndiceSecuencias(serie.fijos);
      final a = predecirEnCorte(
        indice: indice,
        serie: serie,
        t: 40,
        paso: 1,
        tamano: 2,
        turnoObjetivo: 'M',
      );
      final b = predecirEnCorte(
        indice: indice,
        serie: serie,
        t: 120,
        paso: 1,
        tamano: 2,
        turnoObjetivo: 'M',
      );
      expect(a.coincidencias, lessThanOrEqualTo(38));
      expect(b.coincidencias, lessThanOrEqualTo(118));
      expect(a.secuencia.length, 2);
    });

    test('el índice de secuencias encuentra lo que está en los datos', () {
      final fijos = <int>[5, 7, 9, 5, 7, 9, 1];
      final indice = IndiceSecuencias(fijos);
      final encontrados = indice.buscar(1, <int>[5, 7]);
      expect(encontrados, containsAll(<int>[0, 3]));
    });

    test('las estrategias se miden sobre todo el histórico', () {
      final series = construirSeries(datos);
      final medidas = medirEstrategias(
        series,
        config: const ConfiguracionBacktest(calentamiento: 300),
      );
      expect(medidas.length, 10);
      final sorteos = medidas.first.sorteos;
      expect(sorteos, greaterThan(50000),
          reason: 'es la diferencia con el backtest viejo de 240 cortes');
      for (final medida in medidas) {
        expect(medida.sorteos, sorteos);
        // Ninguna estrategia debe separarse del azar más de 4 desvíos.
        expect(medida.z.abs(), lessThan(4),
            reason: '${medida.nombre} con z=${medida.z}');
        // Y todas pierden alrededor del 20 % con pago 80.
        expect(medida.roi, lessThan(0));
        expect(medida.roi, greaterThan(-60));
      }
    }, timeout: const Timeout(Duration(minutes: 10)));

    test('los métodos se miden con la lógica del motor actual', () {
      final seriesTurno = construirSeries(datos);
      final seriesEstado = construirSeries(datos, porEstado: true);
      final metodos = medirMetodos(
        seriesTurno,
        seriesEstado,
        config: const ConfiguracionBacktest(calentamiento: 300),
      );
      expect(metodos.length, 5);
      for (final metodo in metodos) {
        expect(metodo.sorteos, greaterThan(1000),
            reason: '${metodo.sigla} debe tener muestra suficiente');
        expect(metodo.top10, greaterThanOrEqualTo(metodo.top3));
        expect(metodo.top3, greaterThanOrEqualTo(metodo.top1));
        // El azar se mide con la lista real que devuelve el método, que suele
        // tener menos de diez candidatos.
        expect(metodo.candidatosPromedio, greaterThan(0));
        expect(metodo.candidatosPromedio, lessThanOrEqualTo(10));
        expect(metodo.azarTop10, lessThanOrEqualTo(10));
        expect(metodo.azarTop3, lessThanOrEqualTo(3));
        expect(metodo.superaElAzar, isFalse,
            reason: '${metodo.sigla} no debe superar el azar');
      }
    }, timeout: const Timeout(Duration(minutes: 10)));
  });
}
