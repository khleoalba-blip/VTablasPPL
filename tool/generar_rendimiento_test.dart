import 'dart:io';

import 'package:vtablasppl/data/parser_sorteos.dart';
import 'package:vtablasppl/logic/backtest.dart';
import 'package:vtablasppl/logic/economia.dart';

/// Genera `lib/logic/rendimiento_medido.dart` con lo que realmente midió el
/// backtest sobre el histórico completo.
///
/// Se corre a mano cuando cambian los datos o el motor:
///
///     flutter test tool/generar_rendimiento_test.dart
///
/// Se deja como test (y no como script suelto) para que use las dependencias
/// de Flutter que ya resuelve `pubspec.yaml`.
void main() {
  final datos = parsearSorteos(
    File('assets/data/sorteos_seed.json').readAsStringSync(),
  );
  // ignore: avoid_print
  print('Sorteos cargados: ${datos.length}');

  final auditoria = ejecutarAuditoria(
    datos,
    config: const ConfiguracionBacktest(calentamiento: 300, pago: 80),
  );

  final buffer = StringBuffer()
    ..writeln('// GENERADO AUTOMÁTICAMENTE — no editar a mano.')
    ..writeln('//')
    ..writeln('// Fuente: backtest walk-forward sobre assets/data/sorteos_seed.json')
    ..writeln('// (${datos.length} sorteos, calentamiento de 300 por serie).')
    ..writeln('// Cada corte usa solo los sorteos anteriores a él.')
    ..writeln('//')
    ..writeln('// Para regenerarlo: flutter test tool/generar_rendimiento_test.dart')
    ..writeln('library;')
    ..writeln()
    ..writeln("import 'rendimiento.dart';")
    ..writeln()
    ..writeln('/// Fecha de la medición.')
    ..writeln("const String kFechaMedicion = '2026-12-11';")
    ..writeln()
    ..writeln('/// Sorteos evaluados (todos los del histórico con datos suficientes).')
    ..writeln('const int kSorteosAuditados = ${auditoria.sorteos};')
    ..writeln()
    ..writeln('/// Pago usado en la medición: fijo 80 por 1.')
    ..writeln('const double kPagoMedicion = 80;')
    ..writeln()
    ..writeln('/// Rendimiento de cada método del motor, medido sobre el histórico.')
    ..writeln('const List<RendimientoMetodo> kRendimientoMetodos =')
    ..writeln('    <RendimientoMetodo>[');

  for (final metodo in auditoria.metodos) {
    buffer
      ..writeln('  RendimientoMetodo(')
      ..writeln("    sigla: '${metodo.sigla}',")
      ..writeln("    nombre: '${metodo.nombre}',")
      ..writeln('    primera: ${_n(metodo.tasaTop1)},')
      ..writeln('    top3: ${_n(metodo.tasaTop3)},')
      ..writeln('    top10: ${_n(metodo.tasaTop10)},')
      ..writeln('    candidatos: ${_n(metodo.candidatosPromedio)},')
      ..writeln('    muestras: ${metodo.sorteos},')
      ..writeln('    z: ${_n(metodo.zTop1, 2)},')
      ..writeln('    coincidencias: ${_n(metodo.coincidenciasPromedio, 2)},')
      ..writeln('    roiTop1: ${_n(metodo.roiTop(1, 80), 1)},')
      ..writeln('  ),');
  }
  buffer
    ..writeln('];')
    ..writeln()
    ..writeln('/// Estrategias de cobertura medidas fuera de muestra.')
    ..writeln('const List<EstrategiaMedida> kEstrategiasMedidas =')
    ..writeln('    <EstrategiaMedida>[');

  final ordenadas = <MedidaEstrategia>[...auditoria.estrategias]
    ..sort((a, b) => b.roi.compareTo(a.roi));
  for (final estrategia in ordenadas) {
    buffer
      ..writeln('  EstrategiaMedida(')
      ..writeln("    nombre: '${_escapar(estrategia.nombre)}',")
      ..writeln("    descripcion: '${_escapar(estrategia.descripcion)}',")
      ..writeln('    acierto: ${_n(estrategia.tasa)},')
      ..writeln('    azar: ${_n(estrategia.azar)},')
      ..writeln('    roi: ${_n(estrategia.roi, 1)},')
      ..writeln('    z: ${_n(estrategia.z, 2)},')
      ..writeln('    p: ${_n(estrategia.p, 3)},')
      ..writeln('    muestras: ${estrategia.sorteos},')
      ..writeln('  ),');
  }
  buffer.writeln('];');

  final salida = File('lib/logic/rendimiento_medido.dart');
  salida.writeAsStringSync(buffer.toString());

  // ignore: avoid_print
  print('Escrito ${salida.path}');
  // ignore: avoid_print
  print(auditoria.veredicto);
  for (final metodo in auditoria.metodos) {
    // ignore: avoid_print
    print('${metodo.sigla}: top1 ${metodo.tasaTop1.toStringAsFixed(2)} % '
        '(z ${metodo.zTop1.toStringAsFixed(2)}, n ${metodo.sorteos}) '
        'ROI ${metodo.roiTop(1, 80).toStringAsFixed(1)} %');
  }
  for (final estrategia in ordenadas) {
    // ignore: avoid_print
    print('${estrategia.nombre}: ${estrategia.tasa.toStringAsFixed(2)} % '
        '(azar ${estrategia.azar.toStringAsFixed(2)} %, '
        'z ${estrategia.z.toStringAsFixed(2)}) '
        'ROI ${estrategia.roi.toStringAsFixed(1)} %');
  }
  // ignore: avoid_print
  print(dinero(-20.0));
}

String _n(double valor, [int decimales = 2]) =>
    valor.toStringAsFixed(decimales);

String _escapar(String texto) => texto.replaceAll("'", r"\'").replaceAll('\n', ' ');
