import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'charadas.dart';
import 'extras_parser.dart';

/// Carga las adivinanzas (asset + copia actualizada) y las actualiza desde la
/// web, igual que hacían los scripts del proyecto original.
class ExtrasService {
  ExtrasService({http.Client? cliente}) : _cliente = cliente ?? http.Client();

  final http.Client _cliente;
  static const String archivo = 'extras_actualizados.json';

  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}$archivo');
  }

  Future<Map<String, Map<String, String>>> _leerOverrides() async {
    try {
      final archivoActual = await _file();
      if (!await archivoActual.exists()) return <String, Map<String, String>>{};
      final crudo = await archivoActual.readAsString();
      if (crudo.trim().isEmpty) return <String, Map<String, String>>{};
      final datos = jsonDecode(crudo);
      if (datos is! Map) return <String, Map<String, String>>{};
      final salida = <String, Map<String, String>>{};
      datos.forEach((clave, valor) {
        if (valor is Map) {
          salida['$clave'] = <String, String>{
            'fecha': '${valor['fecha'] ?? ''}',
            'texto': '${valor['texto'] ?? ''}',
            'imagen': '${valor['imagen'] ?? ''}',
          };
        }
      });
      return salida;
    } catch (_) {
      return <String, Map<String, String>>{};
    }
  }

  Future<void> _guardarOverrides(Map<String, Map<String, String>> datos) async {
    final archivoActual = await _file();
    await archivoActual.writeAsString(jsonEncode(datos));
  }

  /// Lista de secciones con la copia actualizada aplicada (si existe).
  Future<List<SeccionExtra>> cargar() async {
    final base = await Charadas.extras();

    // El almacenamiento local puede no estar disponible (por ejemplo en
    // pruebas): en ese caso se muestran los textos incluidos en la app.
    Map<String, Map<String, String>> overrides;
    try {
      overrides = await _leerOverrides().timeout(const Duration(seconds: 2));
    } catch (_) {
      return base;
    }
    if (overrides.isEmpty) return base;

    return <SeccionExtra>[
      for (final seccion in base)
        if (overrides[seccion.clave] != null)
          SeccionExtra(
            clave: seccion.clave,
            titulo: seccion.titulo,
            texto: '(${overrides[seccion.clave]!['fecha']})\n'
                '${overrides[seccion.clave]!['texto']}',
            imagen: _imagenDe(overrides[seccion.clave]!),
          )
        else
          seccion,
    ];
  }

  String? _imagenDe(Map<String, String> datos) {
    final imagen = datos['imagen'];
    return imagen == null || imagen.isEmpty ? null : imagen;
  }

  /// Descarga una sección y la guarda como copia local.
  Future<SeccionExtra> actualizar(String clave) async {
    final fuente = fuentesExtra.firstWhere((f) => f.clave == clave);
    final html = await _descargar(fuente.url);
    final parseado = parsearExtra(fuente, html);
    if (parseado == null) {
      throw Exception('No se encontró el contenido en la página.');
    }

    final overrides = await _leerOverrides();
    String? imagen = parseado.imagenUrl;
    if (parseado.imagenUrl != null) {
      imagen = await _guardarImagen(clave, parseado.imagenUrl!) ??
          parseado.imagenUrl;
    }
    overrides[clave] = <String, String>{
      'fecha': parseado.fecha,
      'texto': parseado.texto,
      'imagen': imagen ?? '',
    };
    await _guardarOverrides(overrides);

    return SeccionExtra(
      clave: clave,
      titulo: fuente.titulo,
      texto: '(${parseado.fecha})\n${parseado.texto}',
      imagen: imagen,
    );
  }

  Future<String?> _guardarImagen(String clave, String url) async {
    try {
      final respuesta = await _cliente
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 25));
      if (respuesta.statusCode != 200) return null;

      final dir = await getApplicationDocumentsDirectory();
      final carpeta = Directory('${dir.path}${Platform.pathSeparator}extras');
      if (!await carpeta.exists()) await carpeta.create(recursive: true);

      final archivo = File('${carpeta.path}${Platform.pathSeparator}$clave.jpg');
      await archivo.writeAsBytes(respuesta.bodyBytes, flush: true);
      return archivo.path;
    } catch (_) {
      return null;
    }
  }

  /// Actualiza todas las secciones y devuelve los errores encontrados.
  Future<List<String>> actualizarTodas() async {
    final errores = <String>[];
    for (final fuente in fuentesExtra) {
      try {
        await actualizar(fuente.clave);
      } catch (error) {
        errores.add('${fuente.titulo}: $error');
      }
    }
    return errores;
  }

  Future<String> _descargar(String url) async {
    final respuesta = await _cliente.get(
      Uri.parse(url),
      headers: const <String, String>{
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
            'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36',
        'Accept': 'text/html,application/xhtml+xml',
        'Accept-Language': 'es,en;q=0.8',
      },
    ).timeout(const Duration(seconds: 25));

    if (respuesta.statusCode != 200) {
      throw Exception('HTTP ${respuesta.statusCode}');
    }
    return utf8.decode(respuesta.bodyBytes, allowMalformed: true);
  }

  void cerrar() => _cliente.close();
}
