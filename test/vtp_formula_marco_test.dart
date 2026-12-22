// El buscador de fórmulas con el marco de la lotería de referencia: dibujos
// hechos en Georgia (tres turnos) buscados en Florida (dos turnos), el filtro
// de mantener aspecto y las coordenadas que devuelven las apariciones.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/logic/vtp_actions.dart';
import 'package:vtablasppl/logic/vtp_formula_model.dart';
import 'package:vtablasppl/logic/vtp_formula_search.dart';
import 'package:vtablasppl/logic/vtp_language.dart';
import 'package:vtablasppl/models/sorteo.dart';

String _f(DateTime fecha) =>
    '${fecha.day.toString().padLeft(2, '0')}/'
    '${fecha.month.toString().padLeft(2, '0')}/'
    '${(fecha.year % 100).toString().padLeft(2, '0')}';

/// Serie de una lotería con fijos ascendentes por día y turno.
List<Sorteo> _serie({
  int dias = 14,
  String estado = 'FL',
  List<String> turnos = const <String>['M', 'E'],
}) {
  final salida = <Sorteo>[];
  for (var d = 0; d < dias; d++) {
    final fecha = DateTime(2026, 1, 5 + d); // lunes 5/1/2026
    for (var t = 0; t < turnos.length; t++) {
      final valor = (d * 3 + t * 40) % 100;
      salida.add(
        Sorteo(
          date: _f(fecha),
          state: estado,
          draw: turnos[t],
          numbers: '0-0-0',
          fijos: <String>[valor.toString().padLeft(2, '0')],
        ),
      );
    }
  }
  return salida;
}

/// Condición: el ancla (primera casilla del patrón) termina en 0..5.
VtpFormulaCompilada _formulaDigitos(int minimo) {
  final documento = VtpDocumentoFormula();
  final idOperador = documento.crearId();
  final idReferencia = documento.crearId();
  final idNumero = documento.crearId();
  documento.condiciones.add(
    VtpNodoOperador(
      idOperador,
      operador: VtpOperador.mayorIgual,
      izquierda: VtpNodoReferencia(idReferencia, 'A1.1'),
      derecha: VtpNodoNumero(idNumero, minimo),
    ),
  );
  return documento.compilar();
}

void main() {
  group('marco de la lotería de referencia', () {
    test('un dibujo de Georgia se corre entero en Florida sin inventar la Noche', () {
      // Referencia de Georgia (M, E, N); el dibujo usa la fila 3 (Noche de
      // Georgia) y la fila 1 (Día): al buscar en Florida la casilla de
      // Noche no existe y su lectura da error aislado, pero la aparición
      // con solo el ancla se evalúa bien.
      final datos = _serie();
      final indices = indicesDe(datos);
      final referenciaGA = _serie(estado: 'GA', turnos: kTurnosPorState['GA']!)
          .first;
      final busqueda = VtpBuscadorFormula().buscar(
        formula: _formulaDigitos(0),
        indices: indices,
        datos: datos,
        referencia: referenciaGA,
        patron: <String>['A1'],
      );
      // A1 es el ancla: siempre existe en Florida.
      expect(busqueda.apariciones, isNotEmpty);
      expect(busqueda.errores, 0);
    });

    test('la casilla de Noche de Georgia queda sin valor en Florida', () {
      final datos = _serie();
      final indices = indicesDe(datos);
      final referenciaGA = _serie(estado: 'GA', turnos: kTurnosPorState['GA']!)
          .first;
      // Dibujo: ancla A1 y vecina A3 (Noche de Georgia la misma semana).
      final documento = VtpDocumentoFormula();
      final idOperador = documento.crearId();
      documento.condiciones.add(
        VtpNodoOperador(
          idOperador,
          operador: VtpOperador.igual,
          izquierda: VtpNodoReferencia(documento.crearId(), 'A1'),
          derecha: VtpNodoReferencia(documento.crearId(), 'A3'),
        ),
      );
      final busqueda = VtpBuscadorFormula().buscar(
        formula: documento.compilar(),
        indices: indices,
        datos: datos,
        referencia: referenciaGA,
        patron: documento.celdasUsadas(),
      );
      // Ninguna aparición cumple: la casilla de Noche no existe en Florida.
      expect(busqueda.apariciones, isNotEmpty);
      expect(busqueda.aceptadas, 0);
      expect(busqueda.errores, busqueda.apariciones.length);
    });

    test('la fila de la otra lotería se estira para que quepa el dibujo', () {
      final datos = _serie();
      final indices = indicesDe(datos);
      final referenciaGA = _serie(estado: 'GA', turnos: kTurnosPorState['GA']!)
          .first;
      // Dibujo profundo: ancla en la fila 7 de Georgia (semana 3 con tres
      // turnos). En Florida la rejilla se estira y el ancla sigue existiendo.
      final documento = VtpDocumentoFormula();
      final idOperador = documento.crearId();
      documento.condiciones.add(
        VtpNodoOperador(
          idOperador,
          operador: VtpOperador.mayorIgual,
          izquierda: VtpNodoReferencia(documento.crearId(), 'G7'),
          derecha: VtpNodoNumero(documento.crearId(), 0),
        ),
      );
      final busqueda = VtpBuscadorFormula().buscar(
        formula: documento.compilar(),
        indices: indices,
        datos: datos,
        referencia: referenciaGA,
        patron: documento.celdasUsadas(),
      );
      expect(busqueda.apariciones, isNotEmpty);
      // La rejilla de cada aparición publicó más de dos semanas.
      expect(
        busqueda.apariciones.first.casillas.keys
            .map((clave) => int.parse(clave.substring(1)))
            .reduce((a, b) => a > b ? a : b),
        greaterThan(4),
      );
    });
  });

  group('mantener aspecto', () {
    test('descarta las apariciones donde el dibujo cruza la semana', () {
      final datos = _serie();
      final indices = indicesDe(datos);
      final referencia = datos.first; // lunes: columna B

      // Dibujo: ancla A1 (domingo) y G1 (sábado): en Florida cabe siempre.
      // Al revés (ancla G1 y A1) cruza el borde salvo cuando el ancla cae
      // al final de la semana: con mantener aspecto esas no cuentan.
      final documento = VtpDocumentoFormula();
      final idOperador = documento.crearId();
      documento.condiciones.add(
        VtpNodoOperador(
          idOperador,
          operador: VtpOperador.mayorIgual,
          izquierda: VtpNodoReferencia(documento.crearId(), 'A1'),
          derecha: VtpNodoNumero(documento.crearId(), 0),
        ),
      );
      final patron = <String>['G1', 'A1']; // ancla G1, vecina A1 (−6 días)

      final sinAspecto = VtpBuscadorFormula().buscar(
        formula: documento.compilar(),
        indices: indices,
        datos: datos,
        referencia: referencia,
        patron: patron,
      );
      final conAspecto = VtpBuscadorFormula().buscar(
        formula: documento.compilar(),
        indices: indices,
        datos: datos,
        referencia: referencia,
        patron: patron,
        filtros: const FiltrosFormula(mantenerAspecto: true),
      );
      // Con aspecto solo quedan las apariciones cuyo ancla cae en sábado
      // (la figura entera dentro de la semana).
      expect(conAspecto.apariciones.length, lessThan(sinAspecto.apariciones.length));
      expect(
        conAspecto.apariciones.every(
          (a) => a.fecha.weekday == DateTime.saturday,
        ),
        isTrue,
      );
    });
  });

  group('coordenadas de las apariciones', () {
    test('las casillas usadas quedan marcadas y el ancla señalado', () {
      final datos = _serie();
      final indices = indicesDe(datos);
      final referencia = datos.first; // lunes M

      // Condición A1 ≥ 0 (siempre cierta) con acción Marcar A1.
      final documento = VtpDocumentoFormula();
      final idOperador = documento.crearId();
      documento.condiciones.add(
        VtpNodoOperador(
          idOperador,
          operador: VtpOperador.mayorIgual,
          izquierda: VtpNodoReferencia(documento.crearId(), 'A1'),
          derecha: VtpNodoNumero(documento.crearId(), 0),
        ),
      );
      documento.acciones.add(
        VtpAccionMarcarFormula(documento.crearId(), 'A1'),
      );
      final busqueda = VtpBuscadorFormula().buscar(
        formula: documento.compilar(),
        indices: indices,
        datos: datos,
        referencia: referencia,
        patron: documento.celdasUsadas(),
      );
      expect(busqueda.aceptadas, busqueda.apariciones.length);
      final primera = busqueda.apariciones.first;
      expect(primera.celdaAncla, isNotNull);
      expect(primera.celdasPatron, contains(primera.celdaAncla));
      expect(primera.celdasMarcadas, contains(primera.celdaAncla));
      expect(primera.domingoInicial, isNotNull);
      // La marca lleva el fijo del ancla.
      expect(
        primera.resultado.marcas.single.valor.valor,
        primera.casillas[primera.celdaAncla],
      );
    });

    test('los resultados salen de la más nueva a la más vieja', () {
      final datos = _serie(dias: 6);
      final indices = indicesDe(datos);
      final busqueda = VtpBuscadorFormula().buscar(
        formula: _formulaDigitos(0),
        indices: indices,
        datos: datos,
        referencia: datos.first,
        patron: <String>['A1'],
      );
      final fechas = busqueda.apariciones.map((a) => a.fecha).toList();
      for (var i = 1; i < fechas.length; i++) {
        // Del más nuevo al más viejo: nunca crece (el mismo día puede tener
        // varias apariciones, una por turno).
        expect(fechas[i].isAfter(fechas[i - 1]), isFalse);
      }
    });
  });

  group('filtros', () {
    test('el resumen y las etiquetas describen los filtros activos', () {
      const filtros = FiltrosFormula(
        estados: <String>{'FL'},
        turnos: <String>{'M'},
        semana: true,
        mantenerAspecto: true,
      );
      expect(filtros.activo, isTrue);
      expect(filtros.etiquetas, containsAll(<String>['Florida', 'Día']));
      expect(filtros.etiquetas, contains('Mantener aspecto'));
      expect(filtros.resumen, startsWith('Busca'));
    });

    test('la búsqueda sin mantener aspecto sigue contando todas', () {
      final datos = _serie();
      final indices = indicesDe(datos);
      final busqueda = VtpBuscadorFormula().buscar(
        formula: _formulaDigitos(0),
        indices: indices,
        datos: datos,
        referencia: datos.first,
        patron: <String>['A1'],
      );
      expect(busqueda.serie, 28);
      expect(busqueda.apariciones, hasLength(28));
      expect(busqueda.errores, 0);
    });
  });
}
