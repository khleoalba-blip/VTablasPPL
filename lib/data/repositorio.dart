import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../logic/economia.dart';
import '../models/prediccion_guardada.dart';
import '../models/regla_color.dart';
import '../models/sorteo.dart';
import 'parser_sorteos.dart';

/// Persistencia local: JSON de sorteos y JSON de reglas de color.
///
/// La primera vez que arranca la app se copia la base semilla incluida en
/// `assets/data/sorteos_seed.json` (1988 en adelante). El parseo y el ordenado
/// se hacen en un isolate para no bloquear la interfaz.
class Repositorio {
  static const String archivoDatos = 'sorteos_unificados_con_fijos.json';
  static const String archivoReglas = 'reglas_color.json';
  static const String archivoHistorial = 'historial_predicciones.json';
  static const String archivoFiltros = 'filtros_tabla.json';
  static const String archivoAlertas = 'alertas_leidas.json';
  static const String archivoPago = 'pago_banca.json';

  /// Color puesto a mano en casillas de la tabla: `aaaammdd|turno` → hex.
  static const String archivoColoresManuales = 'colores_manuales.json';

  /// Copia del historial de predicciones a la vista del usuario, en la carpeta
  /// de descargas del teléfono. Es la que sobrevive a una desinstalación.
  static const String carpetaDescargas = 'vtablasppl';
  static const String archivoPrdcn = 'Prdcn.json';

  /// Marca de la semilla aplicada. Si cambia la semilla, se sube el número
  /// para que las instalaciones existentes la vuelvan a fusionar.
  static const String _marcaSemilla = 'semilla_1988_v1.ok';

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
    final marca = await _archivo(_marcaSemilla);

    if (sembrarSiNoExiste && !await marca.exists()) {
      await _aplicarSemilla(archivo);
      await marca.writeAsString('ok');
    } else if (!await archivo.exists()) {
      return <Sorteo>[];
    }

    return compute(_leerYParsear, archivo.path);
  }

  /// Copia la semilla o, si ya hay datos (por ejemplo de una versión anterior),
  /// la fusiona sin perder nada de lo que tenga el usuario.
  Future<void> _aplicarSemilla(File archivo) async {
    final datos = await rootBundle.load('assets/data/sorteos_seed.json');
    final bytes =
        datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes);

    if (!await archivo.exists()) {
      await archivo.writeAsBytes(bytes, flush: true);
      return;
    }

    final temporal = await _archivo('semilla_temporal.json');
    await temporal.writeAsBytes(bytes, flush: true);
    try {
      await compute(_fusionarArchivos, <String>[archivo.path, temporal.path]);
    } finally {
      if (await temporal.exists()) await temporal.delete();
    }
  }

  Future<void> guardarDatos(List<Sorteo> datos) async {
    final archivo = await _archivo(archivoDatos);
    // Serializar 64.000 registros en el hilo de UI congela la pantalla, así que
    // se hace en otro isolate.
    final json = await compute(_serializar, datos);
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

  /// Colores manuales de casillas. Si el archivo falta o está roto se
  /// devuelve un mapa vacío: la tabla se ve igual que siempre.
  Future<Map<String, String>> cargarColoresManuales() async {
    try {
      final archivo = await _archivo(archivoColoresManuales);
      if (!await archivo.exists()) return <String, String>{};
      final datos = jsonDecode(await archivo.readAsString());
      if (datos is! Map) return <String, String>{};
      return <String, String>{
        for (final entrada in datos.entries)
          if (entrada.value is String) '${entrada.key}': entrada.value as String,
      };
    } catch (_) {
      return <String, String>{};
    }
  }

  Future<void> guardarColoresManuales(Map<String, String> colores) async {
    final archivo = await _archivo(archivoColoresManuales);
    await archivo.writeAsString(jsonEncode(colores));
  }

  Future<void> guardarReglas(List<ReglaColor> reglas) async {
    final archivo = await _archivo(archivoReglas);
    await archivo.writeAsString(
      jsonEncode(reglas.map((r) => r.toJson()).toList()),
    );
  }

  Future<List<PrediccionGuardada>> cargarHistorial() async {
    final archivo = await _archivo(archivoHistorial);
    if (!await archivo.exists()) return <PrediccionGuardada>[];
    try {
      final crudo = await archivo.readAsString();
      if (crudo.trim().isEmpty) return <PrediccionGuardada>[];
      final decodificado = jsonDecode(crudo);
      if (decodificado is! List) return <PrediccionGuardada>[];
      final salida = <PrediccionGuardada>[];
      for (final item in decodificado) {
        if (item is Map) {
          final prediccion =
              PrediccionGuardada.fromJson(Map<String, dynamic>.from(item));
          if (prediccion != null) salida.add(prediccion);
        }
      }
      return salida;
    } catch (_) {
      return <PrediccionGuardada>[];
    }
  }

  Future<void> guardarHistorial(List<PrediccionGuardada> historial) async {
    final archivo = await _archivo(archivoHistorial);
    await archivo.writeAsString(
      jsonEncode(historial.map((p) => p.toJson()).toList()),
    );
  }

  Future<Map<String, dynamic>?> cargarFiltros() async {
    try {
      final archivo = await _archivo(archivoFiltros);
      if (!await archivo.exists()) return null;
      final crudo = await archivo.readAsString();
      if (crudo.trim().isEmpty) return null;
      final datos = jsonDecode(crudo);
      return datos is Map ? Map<String, dynamic>.from(datos) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> guardarFiltros(Map<String, dynamic> datos) async {
    final archivo = await _archivo(archivoFiltros);
    await archivo.writeAsString(jsonEncode(datos));
  }

  /// Pago de la banca configurado por el usuario (fijo y centena).
  ///
  /// Es una preferencia opcional: si el almacenamiento no responde, se arranca
  /// con el pago estándar antes que dejar la app colgada en la pantalla de
  /// carga.
  Future<PagoBanca?> cargarPago() async {
    try {
      return await _leerPago().timeout(const Duration(seconds: 2));
    } catch (_) {
      return null;
    }
  }

  Future<PagoBanca?> _leerPago() async {
    final archivo = await _archivo(archivoPago);
    if (!await archivo.exists()) return null;
    final crudo = await archivo.readAsString();
    if (crudo.trim().isEmpty) return null;
    final datos = jsonDecode(crudo);
    if (datos is! Map) return null;
    return PagoBanca.fromJson(Map<String, dynamic>.from(datos));
  }

  Future<void> guardarPago(PagoBanca pago) async {
    final archivo = await _archivo(archivoPago);
    await archivo.writeAsString(jsonEncode(pago.toJson()));
  }

  /// Lee las marcas de la campana. El archivo guarda dos fechas: la última
  /// lectura (`iso`) y la última limpieza del panel (`panel`).
  Future<Map<String, dynamic>> _leerMarcasAlertas() async {
    try {
      final archivo = await _archivo(archivoAlertas);
      if (!await archivo.exists()) return <String, dynamic>{};
      final datos = jsonDecode(await archivo.readAsString());
      if (datos is Map) return Map<String, dynamic>.from(datos);
      return <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Future<DateTime?> _leerMarca(String clave) async {
    final datos = await _leerMarcasAlertas();
    final valor = datos[clave];
    return valor is String ? DateTime.tryParse(valor) : null;
  }

  Future<void> _guardarMarca(String clave, DateTime fecha) async {
    final datos = await _leerMarcasAlertas();
    datos[clave] = fecha.toIso8601String();
    final archivo = await _archivo(archivoAlertas);
    await archivo.writeAsString(jsonEncode(datos));
  }

  /// Carpeta `Descargas/vtablasppl`.
  ///
  /// En Android la carpeta pública de descargas es la primera opción; si el
  /// sistema no deja escribir ahí (permiso de almacenamiento sin conceder), se
  /// usa la carpeta de descargas de la app, que siempre está disponible. En
  /// escritorio se pregunta al sistema.
  Future<Directory?> _dirDescargas() async {
    final candidatos = <Directory>[];
    try {
      if (Platform.isAndroid) {
        candidatos
            .add(Directory('/storage/emulated/0/Download/$carpetaDescargas'));
      } else {
        final descargas = await getDownloadsDirectory();
        if (descargas != null) {
          candidatos
              .add(Directory('${descargas.path}${Platform.pathSeparator}'
                  '$carpetaDescargas'));
        }
      }
    } catch (_) {
      // Sin carpeta de descargas del sistema: queda la de documentos.
    }
    try {
      final documentos = await _dir();
      candidatos.add(
        Directory('${documentos.path}${Platform.pathSeparator}$carpetaDescargas'),
      );
    } catch (_) {
      // Sin documentos de la app no hay dónde escribir.
    }

    for (final carpeta in candidatos) {
      try {
        if (!await carpeta.exists()) await carpeta.create(recursive: true);
        // Se prueba escribir de verdad: el acceso a Descargas públicas depende
        // de la versión de Android; si se deniega, se usa la carpeta privada.
        final prueba = File('${carpeta.path}${Platform.pathSeparator}.ok');
        await prueba.writeAsString('ok', flush: true);
        await prueba.delete();
        return carpeta;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  /// Historial de predicciones guardado en `Descargas/vtablasppl/Prdcn.json`.
  ///
  /// Devuelve una lista vacía si todavía no existe el archivo o si el teléfono
  /// no deja leerlo: el historial interno sigue siendo la fuente de verdad.
  Future<List<PrediccionGuardada>> cargarHistorialDescargas() async {
    try {
      final carpeta = await _dirDescargas();
      if (carpeta == null) return <PrediccionGuardada>[];
      final archivo = File('${carpeta.path}${Platform.pathSeparator}$archivoPrdcn');
      if (!await archivo.exists()) return <PrediccionGuardada>[];
      final crudo = await archivo.readAsString();
      if (crudo.trim().isEmpty) return <PrediccionGuardada>[];
      final datos = jsonDecode(crudo);
      if (datos is! List) return <PrediccionGuardada>[];
      final salida = <PrediccionGuardada>[];
      for (final item in datos) {
        if (item is! Map) continue;
        final prediccion =
            PrediccionGuardada.fromJson(Map<String, dynamic>.from(item));
        if (prediccion != null) salida.add(prediccion);
      }
      return salida;
    } catch (_) {
      return <PrediccionGuardada>[];
    }
  }

  /// Escribe la copia externa del historial. No lanza: si el teléfono no deja,
  /// el historial interno ya quedó guardado.
  Future<void> guardarHistorialDescargas(
    List<PrediccionGuardada> historial,
  ) async {
    try {
      final carpeta = await _dirDescargas();
      if (carpeta == null) return;
      final archivo = File('${carpeta.path}${Platform.pathSeparator}$archivoPrdcn');
      await archivo.writeAsString(
        const JsonEncoder.withIndent('  ').convert(<Map<String, dynamic>>[
          for (final prediccion in historial) prediccion.toJson(),
        ]),
        flush: true,
      );
    } catch (_) {
      // Queda la copia interna.
    }
  }

  Future<DateTime?> cargarUltimaLecturaAlertas() => _leerMarca('iso');

  Future<void> guardarUltimaLecturaAlertas(DateTime fecha) =>
      _guardarMarca('iso', fecha);

  /// Cuándo se limpió el panel de notificaciones por última vez.
  Future<DateTime?> cargarPanelLimpiado() => _leerMarca('panel');

  Future<void> guardarPanelLimpiado(DateTime fecha) =>
      _guardarMarca('panel', fecha);
}

/// Lee el archivo y lo parsea. Vive fuera de la clase para poder ejecutarse
/// con `compute` en otro isolate.
List<Sorteo> _leerYParsear(String ruta) {
  final crudo = File(ruta).readAsStringSync();
  return parsearSorteos(crudo);
}

String _serializar(List<Sorteo> datos) {
  return jsonEncode(datos.map((s) => s.toJson()).toList());
}

/// Fusiona el archivo local con la semilla. La base local tiene prioridad.
void _fusionarArchivos(List<String> rutas) {
  final local = File(rutas[0]);
  final semilla = File(rutas[1]);

  final deSemilla = parsearSorteos(semilla.readAsStringSync());
  List<Sorteo> deLocal;
  try {
    deLocal = parsearSorteos(local.readAsStringSync());
  } catch (_) {
    deLocal = <Sorteo>[];
  }

  final fusionados = fusionarSorteos(deSemilla, deLocal);
  local.writeAsStringSync(jsonEncode(fusionados.map((s) => s.toJson()).toList()));
}
