import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vtablasppl/logic/vtp_formula_repository.dart';

void main() {
  late Directory directorio;
  late VtpRepositorioFormulas repositorio;

  setUp(() async {
    directorio = await Directory.systemTemp.createTemp('vtp-formulas-');
    repositorio = VtpRepositorioFormulas(directorio: directorio);
  });

  tearDown(() async {
    if (await directorio.exists()) await directorio.delete(recursive: true);
  });

  test('guarda, recupera y ordena fórmulas con bloques anidados', () async {
    await repositorio.guardar(
      nombre: 'Condicional',
      contenido: {
        'cantidadFilas': 4,
        'casillaSeleccionada': 'D2',
        'bloques': [
          {
            'id': 'b1',
            'tipo': 'condicion',
            'nombre': 'Condición SI',
            'parametro': 'condición lógica',
            'condicion': [
              {'id': 'b2', 'tipo': 'referencia', 'nombre': 'Referencia', 'parametro': 'A1'}
            ],
            'siVerdadero': [
              {'id': 'b3', 'tipo': 'numero', 'nombre': 'Número', 'parametro': '7'}
            ],
            'siFalso': [],
            'expresion': [
              {'id': 'b4', 'tipo': 'indice', 'nombre': 'Índice', 'parametro': ''}
            ],
          }
        ],
      },
    );
    await repositorio.guardar(nombre: 'Aritmética', contenido: {
      'cantidadFilas': 2,
      'casillaSeleccionada': null,
      'bloques': [],
    });

    final formulas = await repositorio.listar();
    expect(formulas.map((f) => f.nombre), ['Aritmética', 'Condicional']);
    expect(formulas.last.contenido['cantidadFilas'], 4);
    final bloque = (formulas.last.contenido['bloques'] as List).single as Map;
    expect((bloque['siVerdadero'] as List).length, 1);
    expect((bloque['expresion'] as List).length, 1);
  });

  test('guardar con el mismo nombre actualiza en lugar de duplicar', () async {
    await repositorio.guardar(nombre: 'Mi fórmula', contenido: {'valor': 1});
    await repositorio.guardar(nombre: ' mi FÓRMULA ', contenido: {'valor': 2});
    final formulas = await repositorio.listar();
    expect(formulas, hasLength(1));
    expect(formulas.single.contenido['valor'], 2);
  });

  test('rechaza nombre vacío y contenido vacío', () async {
    expect(
      () => repositorio.guardar(nombre: '  ', contenido: {'x': 1}),
      throwsFormatException,
    );
    expect(
      () => repositorio.guardar(nombre: 'Fórmula', contenido: {}),
      throwsFormatException,
    );
  });

  test('rechaza un archivo con versión incompatible', () async {
    await File(directorio.path + '/vtp_formulas.json').writeAsString(
      '{"version":99,"formulas":[]}',
    );
    expect(repositorio.listar(), throwsFormatException);
  });
}
