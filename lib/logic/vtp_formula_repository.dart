import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Fórmula guardada del laboratorio visual VTP.
class VtpFormulaGuardada {
  const VtpFormulaGuardada({
    required this.nombre,
    required this.actualizada,
    required this.contenido,
  });

  final String nombre;
  final DateTime actualizada;
  final Map<String, dynamic> contenido;
}

/// Persistencia local versionada de fórmulas VTP.
/// El documento se escribe primero en un temporal para evitar dejar un JSON
/// truncado si la aplicación se cierra durante el guardado.
class VtpRepositorioFormulas {
  VtpRepositorioFormulas({Directory? directorio}) : _directorio = directorio;

  static const int _version = 1;
  final Directory? _directorio;

  Future<File> _archivo() async {
    final directorio = _directorio ?? await getApplicationDocumentsDirectory();
    if (!await directorio.exists()) {
      await directorio.create(recursive: true);
    }
    return File('${directorio.path}/vtp_formulas.json');
  }

  Future<List<VtpFormulaGuardada>> listar() async {
    final archivo = await _archivo();
    if (!await archivo.exists()) return const [];
    final texto = await archivo.readAsString();
    if (texto.trim().isEmpty) return const [];
    final decoded = jsonDecode(texto);
    if (decoded is! Map<String, dynamic> ||
        decoded['version'] != _version ||
        decoded['formulas'] is! List) {
      throw const FormatException('El archivo de fórmulas VTP no tiene un formato compatible.');
    }

    final formulas = <VtpFormulaGuardada>[];
    for (final item in decoded['formulas'] as List) {
      if (item is! Map<String, dynamic> ||
          item['nombre'] is! String ||
          item['actualizada'] is! String ||
          item['contenido'] is! Map) {
        throw const FormatException('Hay una fórmula guardada con datos incompletos.');
      }
      final nombre = (item['nombre'] as String).trim();
      if (nombre.isEmpty || nombre.length > 80) {
        throw const FormatException('El nombre de una fórmula guardada no es válido.');
      }
      formulas.add(VtpFormulaGuardada(
        nombre: nombre,
        actualizada: DateTime.parse(item['actualizada'] as String),
        contenido: Map<String, dynamic>.from(item['contenido'] as Map),
      ));
    }
    formulas.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return List.unmodifiable(formulas);
  }

  Future<void> guardar({
    required String nombre,
    required Map<String, dynamic> contenido,
  }) async {
    final limpio = nombre.trim();
    if (limpio.isEmpty || limpio.length > 80) {
      throw const FormatException('El nombre debe tener entre 1 y 80 caracteres.');
    }
    if (contenido.isEmpty) {
      throw const FormatException('No se puede guardar una fórmula sin contenido.');
    }

    final existentes = (await listar()).toList();
    existentes.removeWhere((formula) => formula.nombre.toLowerCase() == limpio.toLowerCase());
    existentes.add(VtpFormulaGuardada(
      nombre: limpio,
      actualizada: DateTime.now().toUtc(),
      contenido: Map<String, dynamic>.from(contenido),
    ));
    if (existentes.length > 500) {
      throw const FormatException('Se alcanzó el máximo de 500 fórmulas guardadas.');
    }

    final documento = {
      'version': _version,
      'formulas': existentes.map((formula) => {
        'nombre': formula.nombre,
        'actualizada': formula.actualizada.toIso8601String(),
        'contenido': formula.contenido,
      }).toList(growable: false),
    };
    final archivo = await _archivo();
    final temporal = File('${archivo.path}.tmp');
    await temporal.writeAsString(jsonEncode(documento), flush: true);
    await temporal.rename(archivo.path);
  }

  Future<void> eliminar(String nombre) async {
    final existentes = (await listar()).toList()
      ..removeWhere((formula) => formula.nombre == nombre);
    final archivo = await _archivo();
    final temporal = File('${archivo.path}.tmp');
    await temporal.writeAsString(jsonEncode({
      'version': _version,
      'formulas': existentes.map((formula) => {
        'nombre': formula.nombre,
        'actualizada': formula.actualizada.toIso8601String(),
        'contenido': formula.contenido,
      }).toList(growable: false),
    }), flush: true);
    await temporal.rename(archivo.path);
  }
}
