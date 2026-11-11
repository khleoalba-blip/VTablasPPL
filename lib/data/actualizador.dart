import '../core/constants.dart';
import '../models/sorteo.dart';
import 'scraper.dart';

typedef ProgresoCallback = void Function(double progreso, String mensaje);

class ResultadoActualizacion {
  const ResultadoActualizacion({
    required this.datos,
    required this.nuevos,
    required this.reemplazos,
    required this.fallos,
    required this.sinDatos,
  });

  final List<Sorteo> datos;
  final int nuevos;
  final int reemplazos;
  final List<String> fallos;
  final List<String> sinDatos;
}

class _Tarea {
  const _Tarea(this.estado, this.turno, this.anio);
  final String estado;
  final String turno;
  final int anio;

  String get etiqueta => '${estado}_$turno $anio';
}

/// Descarga las páginas del año y fusiona los resultados con la base local.
class Actualizador {
  Actualizador({ScraperLotteryCorner? scraper})
      : _scraper = scraper ?? ScraperLotteryCorner();

  final ScraperLotteryCorner _scraper;

  /// Años a descargar: desde el último año presente en la base hasta el año
  /// actual, nunca por encima de él.
  static List<int> aniosObjetivo(int anioMaximo) {
    final actual = DateTime.now().year;
    final desde = anioMaximo < 1988 ? 1988 : anioMaximo;
    if (desde >= actual) return <int>[actual];
    return <int>[for (var anio = desde; anio <= actual; anio++) anio];
  }

  Future<ResultadoActualizacion> ejecutar({
    required List<Sorteo> actuales,
    required ProgresoCallback onProgreso,
    List<int>? anios,
  }) async {
    final listaAnios = anios ??
        aniosObjetivo(
          actuales.isEmpty
              ? 1988
              : actuales.map((s) => s.anio).reduce((a, b) => a > b ? a : b),
        );
    final tareas = <_Tarea>[];
    for (final anio in listaAnios) {
      for (final clave in kRutasScraping.keys) {
        final partes = clave.split('_');
        tareas.add(_Tarea(partes[0], partes[1], anio));
      }
    }

    onProgreso(0.05, 'Años a descargar: ${listaAnios.join(', ')}');

    final descargados = <List<Sorteo>>[];
    final fallos = <String>[];
    final sinDatos = <String>[];

    for (var i = 0; i < tareas.length; i++) {
      final tarea = tareas[i];
      final ruta = kRutasScraping['${tarea.estado}_${tarea.turno}']!;
      final url = '$kBaseUrl${ruta.replaceAll('{anio}', '${tarea.anio}')}';
      onProgreso(
        0.05 + (i / tareas.length) * 0.70,
        'Descargando ${tarea.etiqueta} (${i + 1}/${tareas.length})',
      );

      try {
        final html = await _scraper.descargarHtml(url);
        if (html == null) {
          onProgreso(
            0.05 + ((i + 1) / tareas.length) * 0.70,
            '  ${tarea.etiqueta}: página no disponible (404), se omite',
          );
          sinDatos.add(tarea.etiqueta);
          continue;
        }
        final sorteos = _scraper.parsear(html, tarea.estado, tarea.turno);
        if (sorteos.isEmpty) {
          onProgreso(
            0.05 + ((i + 1) / tareas.length) * 0.70,
            '  ${tarea.etiqueta}: sin filas reconocidas (posible cambio de HTML)',
          );
          sinDatos.add(tarea.etiqueta);
          continue;
        }
        descargados.add(sorteos);
        onProgreso(
          0.05 + ((i + 1) / tareas.length) * 0.70,
          '  ${tarea.etiqueta}: ${sorteos.length} sorteos leídos',
        );
      } catch (error) {
        onProgreso(
          0.05 + ((i + 1) / tareas.length) * 0.70,
          '  ${tarea.etiqueta}: error ($error)',
        );
        fallos.add(tarea.etiqueta);
      }
    }

    if (descargados.isEmpty) {
      throw Exception(
        'No se pudo leer ninguna página. Se conserva la base local sin cambios.',
      );
    }

    onProgreso(0.82, 'Fusionando con la base local...');

    final mapa = <String, Sorteo>{};
    for (final sorteo in actuales) {
      mapa[sorteo.clave] = sorteo;
    }

    var nuevos = 0;
    var reemplazos = 0;
    for (final lista in descargados) {
      for (final sorteo in lista) {
        final previo = mapa[sorteo.clave];
        if (previo == null) {
          mapa[sorteo.clave] = sorteo;
          nuevos++;
        } else if (previo.numbers != sorteo.numbers) {
          mapa[sorteo.clave] = sorteo;
          reemplazos++;
        }
      }
    }

    final datos = mapa.values.toList()..sort(_ordenar);

    onProgreso(0.95, 'Guardando ${datos.length} registros...');

    return ResultadoActualizacion(
      datos: datos,
      nuevos: nuevos,
      reemplazos: reemplazos,
      fallos: fallos,
      sinDatos: sinDatos,
    );
  }

  static int _ordenar(Sorteo a, Sorteo b) {
    final porFecha = a.orden.compareTo(b.orden);
    if (porFecha != 0) return porFecha;
    final pa = kPrioridad[a.clavePrioridad] ?? 99;
    final pb = kPrioridad[b.clavePrioridad] ?? 99;
    return pa.compareTo(pb);
  }
}
