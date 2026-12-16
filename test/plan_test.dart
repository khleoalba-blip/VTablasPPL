// Pruebas del optimizador de estrategia.
//
// Lo que se comprueba aquí no es que el plan «funcione»: es que la cuenta esté
// bien. La cota capital/meta y el descuento del pago son identidades, y la
// simulación tiene que reproducirlas dentro del error de muestreo.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/plan.dart';

void main() {
  group('techo para una meta', () {
    test('la cota es capital dividido por meta', () {
      final techo = techoParaMeta(capital: 100, meta: 1000, pago: 80);
      expect(techo.cota, closeTo(10, 1e-9));
      expect(techo.yaLlegaste, isFalse);
    });

    test('la cobertura óptima es p·C/T', () {
      // 80 · 100 / 1000 = 8 fijos.
      final techo = techoParaMeta(capital: 100, meta: 1000, pago: 80);
      expect(techo.fijos, 8);
      expect(techo.probabilidad, closeTo(8, 1e-9));
      expect(techo.alcanzaDeUnTiro, isTrue);
    });

    test('la probabilidad es la cota descontada por el pago', () {
      for (final pago in <double>[70, 80, 85, 90, 95, 99]) {
        final techo = techoParaMeta(capital: 250, meta: 4000, pago: pago);
        // La cobertura es entera, así que la identidad se cumple salvo el
        // truncamiento de los fijos: nunca más de un punto por debajo.
        expect(
          techo.probabilidad,
          lessThanOrEqualTo(techo.probabilidadIdeal + 1e-9),
        );
        expect(
          techo.perdidoPorRedondeo,
          inInclusiveRange(0, 1),
          reason: 'con pago $pago el redondeo debe costar menos de un punto',
        );
      }
    });

    test('subir el pago sube la probabilidad aunque la meta no cambie', () {
      final conOchenta = techoParaMeta(capital: 100, meta: 500, pago: 80);
      final conNoventa = techoParaMeta(capital: 100, meta: 500, pago: 90);
      expect(conNoventa.fijos, greaterThan(conOchenta.fijos));
      expect(conNoventa.probabilidad, greaterThan(conOchenta.probabilidad));
    });

    test('con meta menor que el capital no hay nada que jugar', () {
      final techo = techoParaMeta(capital: 500, meta: 300, pago: 80);
      expect(techo.yaLlegaste, isTrue);
      expect(techo.probabilidad, closeTo(100, 1e-9));
      expect(techo.fijos, 0);
    });

    test('sin capital la probabilidad es cero', () {
      final techo = techoParaMeta(capital: 0, meta: 1000, pago: 80);
      expect(techo.probabilidad, 0);
      expect(techo.fijos, 0);
    });

    test('para doblar el capital la cobertura óptima es la mitad del pago', () {
      // T = 2C  →  n = p·C/(2C) = p/2.
      final techo = techoParaMeta(capital: 400, meta: 800, pago: 80);
      expect(techo.fijos, 40);
      expect(techo.probabilidad, closeTo(40, 1e-9));
      expect(techo.cota, closeTo(50, 1e-9));
    });

    test('con pago 100 se alcanza la cota exacta', () {
      // C = 100, T = 200, p = 100 → 50 fijos y 50 % = C/T.
      final techo = techoParaMeta(capital: 100, meta: 200, pago: 100);
      expect(techo.fijos, 50);
      expect(techo.comision, closeTo(0, 1e-9));
      expect(techo.probabilidad, closeTo(techo.cota, 1e-9));
      expect(techo.probabilidad, closeTo(50, 1e-9));
    });

    test('una banca que paga más de lo justo no tiene techo', () {
      // Con pago 120 la banca pierde en cada sorteo: cubrir todo y repetir.
      final techo = techoParaMeta(capital: 100, meta: 1000, pago: 120);
      expect(techo.fijos, 100);
      expect(techo.probabilidad, closeTo(100, 1e-9));
    });
  });

  group('simulación contra la cuenta', () {
    test('un tiro acierta lo que dice la fórmula', () {
      final medido = probabilidadUnTiro(
        capital: 100,
        meta: 1000,
        pago: 80,
        repeticiones: 120000,
      );
      // La fórmula dice 8 %; el error de muestreo ronda 0,08 puntos.
      expect(medido, closeTo(8, 0.35));
    });

    test('repartir el capital no mejora el tiro único', () {
      final filas = compararEstrategias(
        capital: 100,
        meta: 1000,
        pago: 80,
        repeticiones: 4000,
      );
      expect(filas, isNotEmpty);
      final mejor = filas.first;
      expect(mejor.nombre, 'Un solo tiro');
      expect(mejor.probabilidad, greaterThan(6));
    });

    test('repartir en muchos tiros se aleja de la meta', () {
      final unTiro = probabilidadUnTiro(
        capital: 100,
        meta: 1000,
        pago: 80,
        repeticiones: 60000,
      );
      final repartido = probabilidadRepartida(
        capital: 100,
        meta: 1000,
        pago: 80,
        cobertura: 8,
        fraccion: 0.1,
        sorteos: 200,
        repeticiones: 6000,
      );
      expect(repartido, lessThan(unTiro));
    });

    test('la simulación es reproducible', () {
      final a = probabilidadUnTiro(
        capital: 50,
        meta: 900,
        pago: 82,
        repeticiones: 5000,
      );
      final b = probabilidadUnTiro(
        capital: 50,
        meta: 900,
        pago: 82,
        repeticiones: 5000,
      );
      expect(a, b);
    });
  });

  group('aguante del capital', () {
    test('con pago 80 el capital dura cinco veces la pérdida por sorteo', () {
      // Pérdida esperada por sorteo = 20 % de lo apostado.
      final sorteos = sorteosHastaPerderCapital(
        capital: 1000,
        cobertura: 10,
        pago: 80,
      );
      expect(sorteos, closeTo(5, 1e-9));
    });

    test('con pago 100 el capital no se agota nunca', () {
      final sorteos = sorteosHastaPerderCapital(
        capital: 1000,
        cobertura: 10,
        pago: 100,
      );
      expect(sorteos, double.infinity);
    });
  });

  group('reglas de estrategia', () {
    test('hay reglas y ninguna promete ganar', () {
      expect(kReglasEstrategia.length, greaterThanOrEqualTo(5));
      for (final regla in kReglasEstrategia) {
        expect(regla.toLowerCase(), isNot(contains('garantiz')));
      }
    });
  });
}
