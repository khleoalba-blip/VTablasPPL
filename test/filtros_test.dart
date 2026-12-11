import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/economia.dart';
import 'package:vtablasppl/data/repositorio.dart';
import 'package:vtablasppl/models/prediccion_guardada.dart';
import 'package:vtablasppl/models/regla_color.dart';
import 'package:vtablasppl/models/sorteo.dart';
import 'package:vtablasppl/state/app_state.dart';

class _RepoFiltros extends Repositorio {
  _RepoFiltros(this.sorteos);

  final List<Sorteo> sorteos;
  Map<String, dynamic>? guardado;

  @override
  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async =>
      sorteos;

  @override
  Future<List<ReglaColor>> cargarReglas() async => <ReglaColor>[];

  @override
  Future<List<PrediccionGuardada>> cargarHistorial() async =>
      <PrediccionGuardada>[];

  @override
  Future<Map<String, dynamic>?> cargarFiltros() async => guardado;

  @override
  Future<void> guardarFiltros(Map<String, dynamic> datos) async {
    guardado = datos;
  }

  @override
  Future<void> guardarDatos(List<Sorteo> datos) async {}

  @override
  Future<void> guardarReglas(List<ReglaColor> reglas) async {}

  @override
  Future<void> guardarHistorial(List<PrediccionGuardada> historial) async {}

  @override
  Future<PagoBanca?> cargarPago() async => null;
  @override
  Future<void> guardarPago(PagoBanca pago) async {}
}

List<Sorteo> _datos() => <Sorteo>[
      Sorteo(
        date: '01/07/25',
        state: 'FL',
        draw: 'M',
        numbers: '1-2-3',
        fijos: const <String>['23', '32'],
      ),
      Sorteo(
        date: '02/07/25',
        state: 'GA',
        draw: 'E',
        numbers: '4-5-6',
        fijos: const <String>['56', '65'],
      ),
      Sorteo(
        date: '01/01/26',
        state: 'NY',
        draw: 'M',
        numbers: '7-8-9',
        fijos: const <String>['89', '98'],
      ),
    ];

void main() {
  test('el filtro de la tabla se conserva entre sesiones', () async {
    final repo = _RepoFiltros(_datos());

    final primera = AppState(repo);
    await primera.init();
    primera.setEstado('GA');
    primera.setVista(1);
    primera.setAnio('2025');
    primera.setMes(7);
    primera.setZoom(1.3);

    // El guardado está debatido 400 ms.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(repo.guardado, isNotNull);

    final segunda = AppState(repo);
    await segunda.init();

    expect(segunda.estado, 'GA');
    expect(segunda.vista, 1);
    expect(segunda.anio, '2025');
    expect(segunda.mes, 7);
    expect(segunda.zoom, closeTo(1.3, 0.001));

    segunda.dispose();
    primera.dispose();
  });

  test('un filtro guardado inválido se ignora', () async {
    final repo = _RepoFiltros(_datos());
    repo.guardado = <String, dynamic>{
      'anio': '1900',
      'mes': 99,
      'estado': 'XX',
      'vista': 7,
      'zoom': 9,
    };

    final estado = AppState(repo);
    await estado.init();

    expect(estado.anio, anyOf('2025', '2026'));
    expect(estado.mes, isNull);
    expect(estado.estado, 'FL');
    expect(estado.vista, 0);
    expect(estado.zoom, 1.0);

    estado.dispose();
  });
}
