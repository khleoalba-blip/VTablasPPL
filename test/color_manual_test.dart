// El color puesto a mano en una casilla: manda sobre la regla y se guarda.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/logic/tabla_model.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';

class _RepoFalso extends Repositorio {
  Map<String, String> colores = <String, String>{};

  @override
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async =>
      <Sorteo>[
        Sorteo(
          date: '05/01/26',
          state: 'FL',
          draw: 'M',
          numbers: '0-0-0',
          fijos: <String>['12'],
        ),
        Sorteo(
          date: '07/01/26',
          state: 'FL',
          draw: 'M',
          numbers: '0-0-0',
          fijos: <String>['34'],
        ),
      ];

  @override
  Future<List<ReglaColor>> cargarReglas() async => <ReglaColor>[
        const ReglaColor(tipo: 'completo', digito: '12', color: '#00FF00'),
      ];

  @override
  Future<Map<String, String>> cargarColoresManuales() async =>
      Map<String, String>.of(colores);

  @override
  Future<void> guardarColoresManuales(Map<String, String> nuevos) async {
    colores = Map<String, String>.of(nuevos);
  }

  @override
  Future<void> guardarReglas(List<ReglaColor> reglas) async {}

  @override
  Future<void> guardarDatos(List<Sorteo> datos) async {}

  @override
  Future<List<PrediccionGuardada>> cargarHistorial() async =>
      <PrediccionGuardada>[];

  @override
  Future<void> guardarHistorial(List<PrediccionGuardada> historial) async {}

  @override
  Future<PagoBanca?> cargarPago() async => null;

  @override
  Future<void> guardarPago(PagoBanca pago) async {}
}

void main() {
  test('el color manual va por encima de la regla y se puede quitar', () async {
    final repo = _RepoFalso();
    final estado = AppState(repo);
    await estado.init();
    estado.setAnio('2026');
    estado.setEstado('FL');
    estado.setVista(0);
    estado.setMes(1);

    CeldaTabla? celda(String clave) {
      for (final fila in estado.construirTabla()!.filas) {
        for (final c in fila) {
          if (c.clave == clave) return c;
        }
      }
      return null;
    }

    const clave = '20260105|M';
    expect(celda(clave)?.fondo, const Color(0xFF00FF00), reason: 'la regla');

    await estado.setColorManual(clave, '#FF0000');
    expect(celda(clave)?.fondo, const Color(0xFFFF0000));
    expect(estado.coloresManuales[clave], '#FF0000');
    expect(repo.colores[clave], '#FF0000', reason: 'se guarda');
    // La regla sigue viva en las demás casillas.
    expect(celda('20260107|M')?.fondo, isNull);

    await estado.setColorManual(clave, null);
    expect(celda(clave)?.fondo, const Color(0xFF00FF00));
    expect(estado.coloresManuales.containsKey(clave), isFalse);
  });
}
