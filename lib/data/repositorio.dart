import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import '../models/regla_color.dart';
import '../models/sorteo.dart';

/// Persistencia local: JSON de sorteos y JSON de reglas de color.
///
/// La primera vez que arranca la app se copia una base semilla incluida en
/// `assets/data/sorteos_seed.json`, para que la tabla tenga datos incluso sin
/// conexión. A partir de ahí manda siempre el archivo local.
class Repositorio {
  static const String archivoDatos = 'sorteos_unificados_con_fijos.json';
  static const String archivoReglas = 'reglas_color.json';

  Directory? _directorio;

  Future<Directory> _dir() async {
    final cache = _directorio;
    if (cache != null) return cache;
    final dir = await getApplicationDocumentsDirectory();
    _directorio = dir;
    return dir;
  }

  Future<File> _archivo(String nombre) async {
    final dir = await _dir();
    return File('${dir.path}${Platform.pathSeparator}$nombre');
  }

  Future<List<Sorteo>> cargarDatos({bool sembrarSiNoExiste = true}) async {
    final archivo = await _archivo(archivoDatos);
    if (!await archivo.exists()) {
      if (!sembrarSiNoExiste) return <Sorteo>[];
      final semilla = await rootBundle.loadString('assets/data/sorteos_seed.json');
      await archivo.writeAsString(semilla);
    }
    final crudo = await archivo.readAsString();
    if (crudo.trim().isEmpty) return <Sorteo>[];
    final decodificado = jsonDecode(crudo);
    final lista = Sorteo.listaDesdeJson(decodificado);
    lista.sort(_comparar);
    return lista;
  }

  Future<void> guardarDatos(List<Sorteo> datos) async {
    final archivo = await _archivo(archivoDatos);
    final json = jsonEncode(datos.map((s) => s.toJson()).toList());
    await archivo.writeAsString(json);
  }

  Future<List<ReglaColor>> cargarReglas() async {
    final archivo = await _archivo(archivoReglas);
    if (!await archivo.exists()) return <ReglaColor>[];
    final crudo = await archivo.readAsString();
    if (crudo.trim().isEmpty) return <ReglaColor>[];
    final decodificado = jsonDecode(crudo);
    final salida = <ReglaColor>[];
    if (decodificado is List) {
      for (final item in decodificado) {
        if (item is Map) {
          final regla = ReglaColor.fromJson(Map<String, dynamic>.from(item));
          if (regla != null) salida.add(regla);
        }
      }
    }
    return salida;
  }

  Future<void> guardarReglas(List<ReglaColor> reglas) async {
    final archivo = await _archivo(archivoReglas);
    await archivo.writeAsString(
      jsonEncode(reglas.map((r) => r.toJson()).toList()),
    );
  }

  static int _comparar(Sorteo a, Sorteo b) {
    final fa = a.fecha;
    final fb = b.fecha;
    if (fa != null && fb != null) {
      final cmp = fa.compareTo(fb);
      if (cmp != 0) return cmp;
    }
    final pa = kPrioridad[a.clavePrioridad] ?? 99;
    final pb = kPrioridad[b.clavePrioridad] ?? 99;
    return pa.compareTo(pb);
  }
}
