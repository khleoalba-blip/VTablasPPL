// Genera el catálogo de resultados del buscador de métodos.
//
//     flutter test tool/generar_laboratorio_test.dart
//
// Escribe `lib/logic/laboratorio_medido.dart` con lo que encontró el buscador
// en cada ventana de años. Igual que `rendimiento_medido.dart`, ese archivo no
// se edita a mano: se regenera.
@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/logic/backtest.dart';
import 'package:vtablasppl/logic/descubrimiento.dart';
import 'package:vtablasppl/logic/ventana.dart';

const String _salida = 'lib/logic/laboratorio_medido.dart';

String _num(double v, int decimales) => v.toStringAsFixed(decimales);

void _escribir(
  StringBuffer b,
  String variable,
  String etiqueta,
  ResultadoBusqueda r,
) {
  b.writeln('/// Ventana: $etiqueta.');
  b.writeln('const ResultadoVentana $variable = ResultadoVentana(');
  b.writeln("  etiqueta: '${r.ventana.etiqueta}',");
  b.writeln('  cortes: ${r.cortes},');
  b.writeln('  cortesConfirmacion: ${r.cortesConfirmacion},');
  b.writeln('  series: ${r.series},');
  b.writeln('  hipotesis: ${r.hipotesis},');
  b.writeln('  pruebas: ${r.pruebas},');
  b.writeln('  supervivientes: ${r.supervivientes},');
  b.writeln('  maxZ: ${_num(r.maximoZ, 2)},');
  final z10Maximo = r.candidatos.isEmpty
      ? 0.0
      : r.candidatos.map((c) => c.z10.abs()).reduce(
          (a, b) => a > b ? a : b,
        );
  b.writeln('  maxZ10: ${_num(z10Maximo, 2)},');
  b.writeln('  mediaZ: ${_num(r.mediaZ, 2)},');
  b.writeln('  desviacionZ: ${_num(r.desviacionZ, 2)},');
  b.writeln('  pFamiliar: ${_num(r.pFamiliar, 3)},');
  b.writeln('  exceso1: ${_num(r.poder1.excesoDetectable, 2)},');
  b.writeln('  exceso10: ${_num(r.poder10.excesoDetectable, 2)},');
  b.writeln("  veredicto: '${r.veredicto.replaceAll("'", "\\'")}',");

  final top = List<Candidato>.from(r.candidatos)
    ..sort((a, b) => b.z10.abs().compareTo(a.z10.abs()));
  b.writeln('  top: <CandidatoMedido>[');
  for (final c in top.take(6)) {
    b.writeln('    CandidatoMedido(');
    b.writeln("      nombre: '${c.hipotesis.nombre}',");
    b.writeln("      codigo: '${c.hipotesis.codigo}',");
    b.writeln("      familia: '${c.hipotesis.familia.etiqueta}',");
    b.writeln('      tasa1: ${_num(c.tasa1, 2)},');
    b.writeln('      z1: ${_num(c.z1, 2)},');
    b.writeln('      tasa10: ${_num(c.tasa10, 2)},');
    b.writeln('      z10: ${_num(c.z10, 2)},');
    b.writeln('      q: ${_num(c.q1, 3)},');
    b.writeln('      zConfirmacion: ${_num(c.z10Confirmacion, 2)},');
    b.writeln('    ),');
  }
  b.writeln('  ],');
  b.writeln(');');
  b.writeln();
}

void main() {
  test('genera el catálogo', () {
    final datos = parsearSorteos(
      File('assets/data/sorteos_seed.json').readAsStringSync(),
    );
    final series = construirSeries(datos);
    final ultimo = ultimoAnioDe(series);

    final b = StringBuffer();
    b.writeln('// GENERADO AUTOMÁTICAMENTE — no editar a mano.');
    b.writeln('//');
    b.writeln('// Fuente: buscador de métodos sobre assets/data/sorteos_seed.json');
    b.writeln('// (${datos.length} sorteos, ${series.length} series, '
        'último año $ultimo).');
    b.writeln('// Cada ventana se mide por separado: la evaluación se recorta,');
    b.writeln('// el aprendizaje no.');
    b.writeln('//');
    b.writeln('// Para regenerarlo: flutter test tool/generar_laboratorio_test.dart');
    b.writeln('library;');
    b.writeln();
    b.writeln('/// Fecha de la búsqueda.');
    b.writeln("const String kFechaBusqueda = '2026-12-11';");
    b.writeln();
    b.writeln('/// Un método que pasó por el buscador.');
    b.writeln('class CandidatoMedido {');
    b.writeln('  const CandidatoMedido({');
    b.writeln('    required this.nombre,');
    b.writeln('    required this.codigo,');
    b.writeln('    required this.familia,');
    b.writeln('    required this.tasa1,');
    b.writeln('    required this.z1,');
    b.writeln('    required this.tasa10,');
    b.writeln('    required this.z10,');
    b.writeln('    required this.q,');
    b.writeln('    required this.zConfirmacion,');
    b.writeln('  });');
    b.writeln();
    b.writeln('  final String nombre;');
    b.writeln('  final String codigo;');
    b.writeln('  final String familia;');
    b.writeln();
    b.writeln('  /// Acierto del primer fijo, en porcentaje.');
    b.writeln('  final double tasa1;');
    b.writeln('  final double z1;');
    b.writeln();
    b.writeln('  /// Acierto jugando los diez primeros, en porcentaje.');
    b.writeln('  final double tasa10;');
    b.writeln('  final double z10;');
    b.writeln();
    b.writeln('  /// p-valor corregido por falsos descubrimientos.');
    b.writeln('  final double q;');
    b.writeln();
    b.writeln('  /// z en la mitad que la búsqueda no vio.');
    b.writeln('  final double zConfirmacion;');
    b.writeln();
    b.writeln('  bool get sobrevive => q < 0.10 && z10 > 0 && zConfirmacion > 0;');
    b.writeln('}');
    b.writeln();
    b.writeln('/// Lo que encontró el buscador en una ventana.');
    b.writeln('class ResultadoVentana {');
    b.writeln('  const ResultadoVentana({');
    b.writeln('    required this.etiqueta,');
    b.writeln('    required this.cortes,');
    b.writeln('    required this.cortesConfirmacion,');
    b.writeln('    required this.series,');
    b.writeln('    required this.hipotesis,');
    b.writeln('    required this.pruebas,');
    b.writeln('    required this.supervivientes,');
    b.writeln('    required this.maxZ,');
    b.writeln('    required this.maxZ10,');
    b.writeln('    required this.mediaZ,');
    b.writeln('    required this.desviacionZ,');
    b.writeln('    required this.pFamiliar,');
    b.writeln('    required this.exceso1,');
    b.writeln('    required this.exceso10,');
    b.writeln('    required this.veredicto,');
    b.writeln('    required this.top,');
    b.writeln('  });');
    b.writeln();
    b.writeln('  final String etiqueta;');
    b.writeln();
    b.writeln('  /// Cortes evaluados en la mitad de descubrimiento.');
    b.writeln('  final int cortes;');
    b.writeln('  final int cortesConfirmacion;');
    b.writeln('  final int series;');
    b.writeln('  final int hipotesis;');
    b.writeln('  final int pruebas;');
    b.writeln('  final int supervivientes;');
    b.writeln('  final double maxZ;');
    b.writeln();
    b.writeln('  /// Mejor z jugando los diez primeros.');
    b.writeln('  final double maxZ10;');
    b.writeln('  final double mediaZ;');
    b.writeln('  final double desviacionZ;');
    b.writeln('  final double pFamiliar;');
    b.writeln();
    b.writeln('  /// Exceso de acierto que esta ventana puede detectar, en puntos.');
    b.writeln('  final double exceso1;');
    b.writeln('  final double exceso10;');
    b.writeln();
    b.writeln('  final String veredicto;');
    b.writeln('  final List<CandidatoMedido> top;');
    b.writeln();
    b.writeln('  int get totalCortes => cortes + cortesConfirmacion;');
    b.writeln();
    b.writeln('  /// Tasa que habría que ver en los diez primeros para creerle.');
    b.writeln('  double get tasaNecesaria10 => 10 + exceso10;');
    b.writeln('}');
    b.writeln();

    _escribir(
      b,
      'kBusquedaTodo',
      'todo el histórico',
      buscarMetodos(series, config: const ConfiguracionBusqueda()),
    );
    _escribir(
      b,
      'kBusquedaCincoAnios',
      'últimos 5 años',
      buscarMetodos(
        series,
        config: ConfiguracionBusqueda(ventana: VentanaAnios.ultimos(ultimo, 5)),
      ),
    );
    _escribir(
      b,
      'kBusquedaTresAnios',
      'últimos 3 años',
      buscarMetodos(
        series,
        config: ConfiguracionBusqueda(ventana: VentanaAnios.ultimos(ultimo, 3)),
      ),
    );
    _escribir(
      b,
      'kBusquedaActual',
      'año actual y anterior',
      buscarMetodos(
        series,
        config: ConfiguracionBusqueda(
          ventana: VentanaAnios.actualYAnterior(ultimo),
        ),
      ),
    );

    b.writeln('/// Las cuatro ventanas, de la más larga a la más corta.');
    b.writeln('const List<ResultadoVentana> kVentanasMedidas = <ResultadoVentana>[');
    b.writeln('  kBusquedaTodo,');
    b.writeln('  kBusquedaCincoAnios,');
    b.writeln('  kBusquedaTresAnios,');
    b.writeln('  kBusquedaActual,');
    b.writeln('];');

    File(_salida).writeAsStringSync(b.toString());
    stdout.writeln('escrito $_salida');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
