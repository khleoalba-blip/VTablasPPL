import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Acceso a los datos de charadas que vienen con la app.
class Charadas {
  Charadas._();

  static Map<String, List<String>>? _porNumero;
  static Map<String, List<CadenaCharada>>? _cadena;

  static Future<Map<String, List<String>>> numeros() async {
    final cache = _porNumero;
    if (cache != null) return cache;

    final crudo = await rootBundle.loadString('assets/data/charada.json');
    final datos = jsonDecode(crudo) as Map<String, dynamic>;
    final mapa = <String, List<String>>{};
    datos.forEach((clave, valor) {
      if (valor is List) {
        mapa[clave] = valor.whereType<String>().toList();
      }
    });
    _porNumero = mapa;
    return mapa;
  }

  static Future<Map<String, List<CadenaCharada>>> cadena() async {
    final cache = _cadena;
    if (cache != null) return cache;

    final crudo = await rootBundle.loadString('assets/data/cadena_charada.json');
    final datos = jsonDecode(crudo) as Map<String, dynamic>;
    final mapa = <String, List<CadenaCharada>>{};
    datos.forEach((clave, valor) {
      if (valor is List) {
        mapa[clave] = <CadenaCharada>[
          for (final item in valor)
            if (item is Map)
              CadenaCharada(
                numero: '${item['number'] ?? ''}',
                palabra: '${item['word'] ?? ''}',
                icono: '${item['icon'] ?? ''}',
              ),
        ];
      }
    });
    _cadena = mapa;
    return mapa;
  }
}

class CadenaCharada {
  const CadenaCharada({
    required this.numero,
    required this.palabra,
    required this.icono,
  });

  final String numero;
  final String palabra;
  final String icono;
}
