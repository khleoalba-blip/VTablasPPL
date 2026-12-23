// Buscador de fórmulas: la rejilla que arma para cada sorteo, los filtros de
// lotería/turno/día y el conteo de aceptadas.
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/core/constants.dart';
import 'package:vtablasppl/logic/patron_tabla.dart';
import 'package:vtablasppl/logic/vtp_formula_model.dart';
import 'package:vtablasppl/logic/vtp_formula_search.dart';
import 'package:vtablasppl/logic/vtp_language.dart';
import 'package:vtablasppl/models/sorteo.dart';

String _f(DateTime fecha) =>
    '${fecha.day.toString().padLeft(2, '0')}/'
    '${fecha.month.toString().padLeft(2, '0')}/'
    '${(fecha.year % 100).toString().padLeft(2, '0')}';

/// Dos semanas de dos turnos de Florida, con fijos ascendentes.
List<Sorteo> _serie({int dias = 14, String estado = 'FL'}) {
  final salida = <Sorteo>[];
  for (var d = 0; d < dias; d++) {
    final fecha = DateTime(2026, 1, 5 + d); // lunes 5/1/2026
    for (final turno in kTurnosPorState[estado]!) {
      final valor = (d * 3 + turno.codeUnitAt(0)) % 100;
      salida.add(
        Sorteo(
          date: _f(fecha),
          state: estado,
          draw: turno,
          numbers: '0-0-0',
          fijos: <String>[
            valor.toString().padLeft(2, '0'),
            valor.toString().padLeft(2, '0').split('').reversed.join(),
          ],
        ),
      );
    }
  }
  return salida;
}

/// Condición: primer dígito del ancla (A1.1) ≥ minimo.
VtpFormulaCompilada _formulaDigitos(int minimo) {
  final documento = VtpDocumentoFormula();
  final idOperador = documento.crearId();
  final idReferencia = documento.crearId();
  final idNumero = documento.crearId();
  documento.condicion = VtpNodoOperador(
    idOperador,
    operador: VtpOperador.mayorIgual,
    izquierda: VtpNodoReferencia(idReferencia, 'A1.1'),
    derecha: VtpNodoNumero(idNumero, minimo),
  );
  return documento.compilar();
}

void main() {
  _grupoRejillaGeorgia();
  group('rejilla del buscador', () {
    test('el ancla cae en la fila de su turno con su fijo', () {
      final datos = _serie();
      final indices = indicesDe(datos);
      final buscador = VtpBuscadorFormula();
      final contexto = buscador.contextoDePrueba(
        sorteo: datos.first, // lunes 5/1, turno M
        turnos: kTurnosPorState['FL']!,
        semanas: VtpBuscadorFormula.semanasRejilla,
        indice: indices['FL']!,
        patron: <String>{'A1'},
      );
      expect(contexto, isNotNull);
      // Lunes: columna B. El ancla del dibujo A1 cae en B1 (semana 1, M).
      expect(contexto!.casillas['B1']?.valor, isNotNull);
      // La referencia A1 resuelve al ancla: el primer fijo del lunes M.
      expect(
        contexto.resolver('A1').valor,
        contexto.casillas['B1']?.valor,
      );
    });

    test('la rejilla publica todas las casillas con fijo del índice', () {
      final datos = _serie();
      final indices = indicesDe(datos);
      final buscador = VtpBuscadorFormula();
      final contexto = buscador.contextoDePrueba(
        sorteo: datos.first,
        turnos: kTurnosPorState['FL']!,
        semanas: VtpBuscadorFormula.semanasRejilla,
        indice: indices['FL']!,
      );
      // 13 días con datos (5..17 de enero) × 2 turnos = 26 casillas: el
      // domingo 4 no existe en la serie de prueba.
      expect(contexto!.casillas.length, 26);
    });

    test('las referencias del dibujo siguen el marco relativo', () {
      final datos = _serie();
      final indices = indicesDe(datos);
      final buscador = VtpBuscadorFormula();
      // Dibujo: ancla A1 y vecina C1 (dos días después en la misma semana).
      final contexto = buscador.contextoDePrueba(
        sorteo: datos.first, // lunes M
        turnos: kTurnosPorState['FL']!,
        semanas: VtpBuscadorFormula.semanasRejilla,
        indice: indices['FL']!,
        patron: <String>{'A1', 'C1'},
      );
      expect(contexto, isNotNull);
      // A1 → lunes (B1); C1 → miércoles de la misma semana (D1).
      expect(contexto!.resolver('C1').valor, contexto.casillas['D1']?.valor);
    });
  });

  group('búsqueda con filtros', () {
    test('cuenta aceptadas y rechazadas sobre el histórico', () {
      final datos = _serie();
      final indices = indicesDe(datos);
      final busqueda = VtpBuscadorFormula().buscar(
        formula: _formulaDigitos(5),
        indices: indices,
        datos: datos,
        referencia: datos.first,
        patron: <String>{'A1'},
      );
      // Apariciones: un sorteo por día/turno con fijo (28).
      expect(busqueda.serie, 28);
      expect(busqueda.apariciones.length, 28);
      expect(busqueda.aceptadas + busqueda.rechazadas, 28);
      expect(busqueda.errores, 0);
    });

    test('el filtro de turnos recorta la serie', () {
      final datos = _serie();
      final indices = indicesDe(datos);
      final busqueda = VtpBuscadorFormula().buscar(
        formula: _formulaDigitos(0),
        indices: indices,
        datos: datos,
        referencia: datos.first,
        patron: <String>{'A1'},
        filtros: FiltrosFormula(turnos: <String>{'M'}),
      );
      expect(busqueda.serie, 14);
      expect(
        busqueda.apariciones.every((a) => a.turno == 'M'),
        isTrue,
      );
    });

    test('el filtro de día del mes deja solo los días iguales', () {
      final datos = _serie(dias: 20);
      final indices = indicesDe(datos);
      final referencia = datos.firstWhere((s) => s.dia == 6 && s.draw == 'M');
      final busqueda = VtpBuscadorFormula().buscar(
        formula: _formulaDigitos(0),
        indices: indices,
        datos: datos,
        referencia: referencia,
        patron: <String>{'A1'},
        filtros: FiltrosFormula(diaMes: true),
      );
      expect(busqueda.apariciones, isNotEmpty);
      expect(busqueda.apariciones.every((a) => a.fecha.day == 6), isTrue);
    });

    test('el filtro de semana deja solo el mismo día de la semana', () {
      final datos = _serie(dias: 20);
      final indices = indicesDe(datos);
      final referencia = datos.first; // lunes
      final busqueda = VtpBuscadorFormula().buscar(
        formula: _formulaDigitos(0),
        indices: indices,
        datos: datos,
        referencia: referencia,
        patron: <String>{'A1'},
        filtros: FiltrosFormula(semana: true),
      );
      expect(busqueda.apariciones, isNotEmpty);
      expect(
        busqueda.apariciones.every((a) => a.fecha.weekday == 1),
        isTrue,
      );
    });

    test('sin datos de la lotería la búsqueda no revienta', () {
      final datos = _serie(estado: 'GA');
      final indices = indicesDe(datos);
      // FL no existe en los índices: la búsqueda de FL devuelve cero.
      final busqueda = VtpBuscadorFormula().buscar(
        formula: _formulaDigitos(0),
        indices: indices,
        datos: datos,
        referencia: datos.first,
        patron: <String>{'A1'},
        filtros: FiltrosFormula(estados: <String>{'FL'}),
      );
      expect(busqueda.apariciones, isEmpty);
      expect(busqueda.serie, 0);
    });
  });
}

/// Serie de Georgia con sus tres turnos, fijos ascendentes por día.
List<Sorteo> _serieGA({int dias = 14}) {
  final salida = <Sorteo>[];
  for (var d = 0; d < dias; d++) {
    final fecha = DateTime(2026, 1, 5 + d); // lunes 5/1/2026
    for (final turno in kTurnosPorState['GA']!) {
      final valor = (d * 3 + turno.codeUnitAt(0)) % 100;
      salida.add(
        Sorteo(
          date: _f(fecha),
          state: 'GA',
          draw: turno,
          numbers: '0-0-0',
          fijos: <String>[
            valor.toString().padLeft(2, '0'),
            valor.toString().padLeft(2, '0').split('').reversed.join(),
          ],
        ),
      );
    }
  }
  return salida;
}

void _grupoRejillaGeorgia() {
  group('rejilla por fila de turno (Georgia)', () {
    test('cada fila de la rejilla es un turno de una semana', () {
      final datos = _serieGA();
      final indices = indicesDe(datos);
      final buscador = VtpBuscadorFormula();
      // Dibujo: ancla A1 (Día) y vecina A2 (Tarde del mismo día).
      final contexto = buscador.contextoDePrueba(
        sorteo: datos.first, // lunes 5/1, turno M
        turnos: kTurnosPorState['GA']!,
        semanas: VtpBuscadorFormula.semanasRejilla,
        indice: indices['GA']!,
        patron: <String>{'A1', 'A2'},
      );
      expect(contexto, isNotNull);
      // Lunes: columna B. El ancla A1 (Día) cae en B1 y su vecina A2 (Tarde
      // del mismo día) cae en B2: la fila 2 es el turno Tarde de la semana 1,
      // no otro bloque pegado al costado.
      expect(contexto!.casillas['B1']?.valor, isNotNull);
      expect(contexto.casillas['B2']?.valor, isNotNull);
      // La referencia A2 (Tarde del dibujo) resuelve a la fila 2 (Tarde).
      expect(
        contexto.resolver('A2').valor,
        contexto.casillas['B2']?.valor,
      );
      // La fila 3 es el turno Noche de la misma semana: existe en Georgia.
      expect(contexto.casillas['B3']?.valor, isNotNull);
    });

    test('la fila 3 del dibujo en Georgia es la Noche, no otra semana', () {
      final datos = _serieGA();
      final indices = indicesDe(datos);
      final buscador = VtpBuscadorFormula();
      // Dibujo: ancla A1 (Día) y vecina A3 (Noche del mismo día).
      final contexto = buscador.contextoDePrueba(
        sorteo: datos.first, // lunes 5/1, turno M
        turnos: kTurnosPorState['GA']!,
        semanas: VtpBuscadorFormula.semanasRejilla,
        indice: indices['GA']!,
        patron: <String>{'A1', 'A3'},
      );
      expect(contexto, isNotNull);
      // Lunes: columna B. A3 (Noche) cae en B3, el mismo día columna B.
      expect(
        contexto!.resolver('A3').valor,
        contexto.casillas['B3']?.valor,
      );
    });
  });
}
