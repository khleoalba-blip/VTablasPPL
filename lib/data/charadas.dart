import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Acceso a los datos de charadas que vienen con la app.
class Charadas {
  Charadas._();

  static Map<String, List<String>>? _porNumero;
  static Map<String, List<CadenaCharada>>? _cadena;

  /// La cadena de la charada que ya se cargó, si se cargó.
  static Map<String, List<CadenaCharada>>? get cache => _cadena;

  /// La charada por número que ya se cargó: de cada número, sus palabras.
  ///
  /// Es la que se usa para leer la jugada: la primera palabra es la del
  /// número y el resto se muestra aparte. Se carga una vez al arrancar.
  static Map<String, List<String>>? get porNumero => _porNumero;

  /// Carga la charada por número y la cadena sin romper nada si fallan. Se
  /// llama al arrancar la app.
  static Future<void> cargar() async {
    try {
      await numeros();
    } catch (_) {
      // Sin charada el asesor estudia igual, solo que sin las palabras.
    }
    try {
      await cadena();
    } catch (_) {
      // La cadena vieja puede faltar: el estudio no la usa.
    }
  }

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

  static List<CharadaPalabra>? _palabras;

  /// Charada por palabra: cada entrada trae la palabra y sus números.
  static Future<List<CharadaPalabra>> palabras() async {
    final cache = _palabras;
    if (cache != null) return cache;

    final crudo = await rootBundle.loadString('assets/data/charada_palabra.json');
    final datos = jsonDecode(crudo) as Map<String, dynamic>;
    final salida = <CharadaPalabra>[];
    datos.forEach((letra, lista) {
      if (lista is! List) return;
      for (final item in lista) {
        if (item is Map) {
          salida.add(
            CharadaPalabra(
              palabra: '${item['palabra'] ?? ''}',
              numeros: '${item['numeros'] ?? ''}',
            ),
          );
        }
      }
    });
    _palabras = salida;
    return salida;
  }

  static List<SeccionExtra>? _extras;

  /// Las siete secciones de adivinanzas del proyecto original.
  static Future<List<SeccionExtra>> extras() async {
    final cache = _extras;
    if (cache != null) return cache;

    final salida = <SeccionExtra>[];

    salida.add(
      SeccionExtra(
        clave: 'adivinanza',
        titulo: 'Adivinanza',
        texto: await _textoAdivinanza(),
      ),
    );

    const archivos = <String, String>{
      'pronostico': 'Pronóstico',
      'numeros_suerte': 'Número de la suerte',
      'coti_chiquita': 'La Coti Chiquita',
      'los_pasos': 'Los Pasos',
      'miami_fla': 'Miami Fla',
      'otras_adivinanzas': 'Otras adivinanzas',
    };

    for (final entrada in archivos.entries) {
      final datos = await _ultimoContenido(entrada.key);
      if (datos.texto.isEmpty) continue;
      salida.add(SeccionExtra(
        clave: entrada.key,
        titulo: entrada.value,
        texto: datos.texto,
        imagen: datos.imagen,
      ));
    }

    _extras = salida;
    return salida;
  }

  static Future<({String texto, String? imagen})> _ultimoContenido(
    String archivo,
  ) async {
    try {
      final crudo =
          await rootBundle.loadString('assets/data/$archivo.json');
      final datos = jsonDecode(crudo) as Map<String, dynamic>;
      if (datos.isEmpty) return (texto: '', imagen: null);
      final fechas = datos.keys.toList()..sort();
      final registro = datos[fechas.last];
      if (registro is Map) {
        return (
          texto: '(${fechas.last})\n${registro['contenido'] ?? ''}'.trim(),
          imagen: registro['imagen_url'] is String
              ? registro['imagen_url'] as String
              : null,
        );
      }
      return (texto: '', imagen: null);
    } catch (_) {
      return (texto: '', imagen: null);
    }
  }

  static Future<String> _textoAdivinanza() async {
    try {
      final crudo =
          await rootBundle.loadString('assets/data/adivinanzas.json');
      final datos = jsonDecode(crudo) as Map<String, dynamic>;
      if (datos.isEmpty) return '';
      final fechas = datos.keys.toList()..sort();
      final registro = datos[fechas.last];
      if (registro is! Map) return '';

      final probabilidad =
          (registro['probabilidad'] as List?)?.join(', ') ?? '';
      final claves =
          (registro['palabras_claves'] as List?)?.join(', ') ?? '';
      final dia = '${registro['adivinanza dia'] ?? ''}';
      final noche = '${registro['adivinanza noche'] ?? ''}';

      return '(${fechas.last})\n'
          'Probabilidad: $probabilidad\n'
          'Claves: $claves\n\n'
          '$dia\n$noche';
    } catch (_) {
      return '';
    }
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

class CharadaPalabra {
  const CharadaPalabra({required this.palabra, required this.numeros});

  final String palabra;
  final String numeros;
}

class SeccionExtra {
  const SeccionExtra({
    required this.clave,
    required this.titulo,
    required this.texto,
    this.imagen,
  });

  final String clave;
  final String titulo;
  final String texto;

  /// Ruta local o URL de la imagen de la sección (número de la suerte).
  final String? imagen;
}
