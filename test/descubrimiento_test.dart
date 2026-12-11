// Pruebas del buscador de métodos.
//
// La prueba importante no es «encuentra o no encuentra»: es que **encuentre lo
// que sí está**. Por eso hay un control positivo con una serie que tiene una
// regla real escondida (CICLO7), y un control negativo con una serie justa.
// Un buscador que no detecta una regla plantada no sirve para decir que no hay
// nada.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/backtest.dart' show SerieFijos;
import 'package:vtablasppl/logic/descubrimiento.dart';
import 'package:vtablasppl/logic/ventana.dart';

/// Generador reproducible y de calidad.
///
/// Ojo con los LCG caseros: si se usa `semilla*a+b mod 2^31`, los bits bajos
/// quedan periódicos y `% 100` devuelve un ciclo corto. Una «serie justa»
/// generada así tiene estructura, y el buscador la encuentra —con razón—.
/// Por eso aquí se usa el generador de la biblioteca.
class _Azar {
  _Azar(int semilla) : _random = math.Random(semilla);
  final math.Random _random;

  int hasta(int tope) => _random.nextInt(tope);
}

String _orden(int i) {
  final fecha = DateTime.utc(2020, 1, 1).add(Duration(days: i));
  final mes = fecha.month.toString().padLeft(2, '0');
  final dia = fecha.day.toString().padLeft(2, '0');
  return '${fecha.year}$mes$dia';
}

SerieFijos _serie(List<int> fijos) {
  return SerieFijos(
    estado: 'XX',
    turno: 'M',
    fijos: fijos,
    anios: <int>[for (var i = 0; i < fijos.length; i++) 2020 + i ~/ 365],
    ordenes: <int>[for (var i = 0; i < fijos.length; i++) int.parse(_orden(i))],
    turnos: <String>[for (var i = 0; i < fijos.length; i++) 'M'],
  );
}

void main() {
  group('catálogo', () {
    test('tiene cuarenta hipótesis con códigos únicos', () {
      final catalogo = catalogoHipotesis();
      expect(catalogo.length, 40);
      final codigos = catalogo.map((h) => h.codigo).toSet();
      expect(codigos.length, catalogo.length);
    });

    test('cubre las seis familias', () {
      final familias = catalogoHipotesis().map((h) => h.familia).toSet();
      expect(familias.length, FamiliaHipotesis.values.length);
    });
  });

  group('control negativo: serie justa', () {
    test('ninguna hipótesis sobrevive al protocolo', () {
      final azar = _Azar(20260101);
      final fijos = <int>[for (var i = 0; i < 6000; i++) azar.hasta(100)];
      final resultado = buscarMetodos(
        <SerieFijos>[_serie(fijos)],
        config: const ConfiguracionBusqueda(calentamiento: 300),
      );

      expect(resultado.hipotesis, 40);
      expect(resultado.cortes, greaterThan(3000));
      expect(resultado.cortesConfirmacion, greaterThan(1500));
      expect(resultado.supervivientes, 0, reason: resultado.veredicto);
      // En una serie justa los z se reparten alrededor de cero.
      expect(resultado.mediaZ.abs(), lessThan(1.5));
      expect(resultado.maximoZ, lessThan(4));
    });

    test('el veredicto dice que nada supera al azar', () {
      final azar = _Azar(99);
      final fijos = <int>[for (var i = 0; i < 3000; i++) azar.hasta(100)];
      final resultado = buscarMetodos(
        <SerieFijos>[_serie(fijos)],
        config: const ConfiguracionBusqueda(calentamiento: 200),
      );
      expect(resultado.veredicto, contains('ninguno supera al azar'));
    });
  });

  group('control positivo: regla escondida', () {
    test('encuentra el ciclo +7 que está en los datos', () {
      // La mitad de los sorteos sigue la regla f(t) = f(t-1) + 7 (mód 100);
      // la otra mitad es uniforme. Ningún método «general» debe capturarla,
      // pero CICLO7 sí.
      final azar = _Azar(4242);
      final fijos = <int>[37];
      for (var i = 1; i < 6000; i++) {
        if (azar.hasta(2) == 0) {
          fijos.add((fijos[i - 1] + 7) % 100);
        } else {
          fijos.add(azar.hasta(100));
        }
      }

      final resultado = buscarMetodos(
        <SerieFijos>[_serie(fijos)],
        config: const ConfiguracionBusqueda(calentamiento: 300),
      );

      final ciclo = resultado.candidatos.firstWhere(
        (c) => c.hipotesis.codigo == 'CICLO7',
      );
      expect(ciclo.tasa1, greaterThan(20),
          reason: 'la regla debe acertar bastante más que el 1 %');
      expect(ciclo.q1, lessThan(0.10));
      expect(ciclo.sobrevive, isTrue);
      expect(ciclo.z1Confirmacion, greaterThan(0));
      expect(resultado.supervivientes, greaterThanOrEqualTo(1));
    });

    test('encuentra la frecuencia cuando la urna está cargada', () {
      // El fijo 42 sale el 12 % de las veces en lugar del 1 %.
      final azar = _Azar(777);
      final fijos = <int>[];
      for (var i = 0; i < 6000; i++) {
        if (azar.hasta(100) < 12) {
          fijos.add(42);
        } else {
          fijos.add(azar.hasta(100));
        }
      }

      final resultado = buscarMetodos(
        <SerieFijos>[_serie(fijos)],
        config: const ConfiguracionBusqueda(calentamiento: 300),
      );

      final frecuencia = resultado.candidatos.firstWhere(
        (c) => c.hipotesis.codigo == 'FREC100',
      );
      expect(frecuencia.tasa10, greaterThan(15));
      expect(frecuencia.sobrevive, isTrue);
    });
  });

  group('ventana de años', () {
    SerieFijos serieLarga() {
      final azar = _Azar(2024);
      final fijos = <int>[for (var i = 0; i < 4000; i++) azar.hasta(100)];
      return SerieFijos(
        estado: 'XX',
        turno: 'M',
        fijos: fijos,
        anios: <int>[for (var i = 0; i < fijos.length; i++) 2018 + i * 2 ~/ 1000],
        ordenes: <int>[for (var i = 0; i < fijos.length; i++) int.parse(_orden(i))],
        turnos: <String>[for (var i = 0; i < fijos.length; i++) 'M'],
      );
    }

    test('la ventana recorta los cortes evaluados', () {
      final serie = serieLarga();
      final todo = buscarMetodos(
        <SerieFijos>[serie],
        config: const ConfiguracionBusqueda(calentamiento: 100),
      );
      final corta = buscarMetodos(
        <SerieFijos>[serie],
        config: ConfiguracionBusqueda(
          calentamiento: 100,
          ventana: VentanaAnios.ultimos(2025, 2),
        ),
      );
      expect(corta.cortes + corta.cortesConfirmacion,
          lessThan(todo.cortes + todo.cortesConfirmacion));
      expect(corta.ventana.etiqueta, 'Últimos 2 años');
    });

    test('una ventana corta puede menos: su umbral de detección es más alto',
        () {
      final serie = serieLarga();
      final corta = buscarMetodos(
        <SerieFijos>[serie],
        config: ConfiguracionBusqueda(
          calentamiento: 100,
          ventana: VentanaAnios.ultimos(2025, 2),
        ),
      );
      final larga = buscarMetodos(
        <SerieFijos>[serie],
        config: const ConfiguracionBusqueda(calentamiento: 100),
      );
      expect(corta.poder10.excesoDetectable,
          greaterThan(larga.poder10.excesoDetectable));
      expect(corta.poder10.tasaNecesaria, greaterThan(10));
    });

    test('recortarSeries descarta lo que queda fuera', () {
      final serie = serieLarga();
      final recortada =
          recortarSeries(<SerieFijos>[serie], VentanaAnios.ultimos(2025, 2));
      expect(recortada, isNotEmpty);
      for (final s in recortada) {
        for (final anio in s.anios) {
          expect(anio, inInclusiveRange(2024, 2025));
        }
      }
    });

    test('ventana actual y anterior abarca dos años', () {
      final v = VentanaAnios.actualYAnterior(2026);
      expect(v.desde, 2025);
      expect(v.hasta, 2026);
      expect(v.contiene(2025), isTrue);
      expect(v.contiene(2026), isTrue);
      expect(v.contiene(2024), isFalse);
      expect(v.contiene(2027), isFalse);
    });
  });

  group('protocolo', () {
    test('la división entre descubrimiento y confirmación respeta la fracción',
        () {
      final azar = _Azar(31);
      final fijos = <int>[for (var i = 0; i < 4000; i++) azar.hasta(100)];
      final resultado = buscarMetodos(
        <SerieFijos>[_serie(fijos)],
        config: const ConfiguracionBusqueda(
          calentamiento: 200,
          fraccionDescubrimiento: 0.5,
        ),
      );
      final proporcion =
          resultado.cortes / (resultado.cortes + resultado.cortesConfirmacion);
      expect(proporcion, closeTo(0.5, 0.02));
    });

    test('dos corridas dan exactamente lo mismo', () {
      final azar = _Azar(5150);
      final fijos = <int>[for (var i = 0; i < 1500; i++) azar.hasta(100)];
      final serie = _serie(fijos);
      final a = buscarMetodos(
        <SerieFijos>[serie],
        config: const ConfiguracionBusqueda(calentamiento: 100, paso: 3),
      );
      final b = buscarMetodos(
        <SerieFijos>[serie],
        config: const ConfiguracionBusqueda(calentamiento: 100, paso: 3),
      );
      expect(a.cortes, b.cortes);
      for (var i = 0; i < a.candidatos.length; i++) {
        expect(a.candidatos[i].aciertos1, b.candidatos[i].aciertos1);
        expect(a.candidatos[i].aciertos10, b.candidatos[i].aciertos10);
      }
    });

    test('el paso reduce los cortes sin cambiar el orden de magnitud', () {
      final azar = _Azar(6060);
      final fijos = <int>[for (var i = 0; i < 2000; i++) azar.hasta(100)];
      final serie = _serie(fijos);
      final todos = buscarMetodos(
        <SerieFijos>[serie],
        config: const ConfiguracionBusqueda(calentamiento: 100),
      );
      final cadaTres = buscarMetodos(
        <SerieFijos>[serie],
        config: const ConfiguracionBusqueda(calentamiento: 100, paso: 4),
      );
      expect(cadaTres.cortes * 3, lessThan(todos.cortes));
    });

    test('ninguna hipótesis se queda sin cortes', () {
      final azar = _Azar(8080);
      final fijos = <int>[for (var i = 0; i < 1200; i++) azar.hasta(100)];
      final resultado = buscarMetodos(
        <SerieFijos>[_serie(fijos)],
        config: const ConfiguracionBusqueda(calentamiento: 100),
      );
      for (final candidato in resultado.candidatos) {
        expect(candidato.cortes, greaterThan(0));
        expect(candidato.aciertos1, lessThanOrEqualTo(candidato.cortes));
        expect(candidato.aciertos10, greaterThanOrEqualTo(candidato.aciertos3));
      }
    });
  });
}
