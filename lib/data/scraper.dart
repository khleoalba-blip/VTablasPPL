import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/sorteo.dart';

/// Lee los resultados desde las páginas públicas de LotteryCorner.
///
/// No hay login: el HTML del historial anual ya trae todos los sorteos
/// (p. ej. \`https://www.lotterycorner.com/tx/pick-3-day/2019\`).
/// Cada sorteo se publica así (estructura verificada en diciembre de 2026):
///
/// \`\`\`html
/// <li class="lgh-row">
///   <time dateTime="2019-12-31" class="lgh-row__date">
///     Tuesday, December 31, 2019</time>
///   <ul class="lsp-balls"
///      aria-label="Pick 3 Day Tuesday, December 31, 2019 winning numbers">
///     <li class="lcp-ball lsp-ball" data-ball="standard"><span>5</span></li>
///     <li class="lcp-ball lsp-ball" data-ball="standard"><span>9</span></li>
///     <li class="lcp-ball lsp-ball" data-ball="standard"><span>9</span></li>
///     <li class="lcp-ball lsp-ball" data-ball="fireball" data-special="true">
///       <span class="lcp-vh">Fire Ball </span><span>8</span></li>
///   </ul>
/// </li>
/// \`\`\`
///
/// Solo se toman las bolas \`standard\`; la Fire Ball no forma parte del número.
///
/// Nota (corrección dic-2026): antes el dígito de cada bola se leía de un
/// \`aria-label="4"\` dentro del propio \`<li>\`. El sitio ya no publica ese
/// atributo en las bolas: ahora el dígito va dentro de un \`<span>\` hijo, y el
/// único \`aria-label\` de la fila es el del \`<ul>\` (con texto, no con el
/// número). Por eso la versión anterior devolvía SIEMPRE una lista vacía.
class ScraperLotteryCorner {
  ScraperLotteryCorner({http.Client? cliente})
      : _cliente = cliente ?? http.Client();

  final http.Client _cliente;

  /// Fila de un sorteo: \`<li class="lgh-row">\`.
  /// Se usa una expresión regular (y no \`split\` con un texto fijo) para que
  /// no rompa si el sitio añade clases adicionales a la fila.
  static final RegExp _reFila = RegExp(
    r'<li\b[^>]*\blgh-row\b[^>]*>',
    caseSensitive: false,
  );

  /// Fecha del sorteo: \`<time dateTime="2019-12-31" ...>\`.
  /// Hoy llega en camelCase, pero se acepta también \`datetime\` en minúsculas
  /// por si el HTML cambia de estilo.
  static final RegExp _reFecha = RegExp(
    r'<time[^>]*datetime="(\d{4})-(\d{2})-(\d{2})"',
    caseSensitive: false,
  );

  /// Bola completa, incluido su contenido: \`<li ... lcp-ball ...>...</li>\`.
  /// Es imprescindible capturar el contenido porque el dígito ya no está en
  /// un atributo del \`<li>\`, sino en un \`<span>\` hijo.
  static final RegExp _reBola = RegExp(
    r'<li\b[^>]*\blcp-ball\b[^>]*>(.*?)</li>',
    caseSensitive: false,
    dotAll: true,
  );

  /// Dígito dentro del contenido de la bola: \`<span>5</span>\` → \`>5<\`.
  /// Acepta 1 o 2 dígitos por si se reutiliza en juegos con bolas mayores.
  static final RegExp _reValor = RegExp(r'>(\d{1,2})<');

  /// Plan B si algún día el número va suelto: \`<li ...>5</li>\`.
  static final RegExp _reValorSuelto = RegExp(r'(\d{1,2})');

  /// Solo las bolas estándar forman el número (la Fire Ball se descarta).
  static final RegExp _reStandard = RegExp(
    r'data-ball="standard"',
    caseSensitive: false,
  );

  static const Map<String, String> _cabeceras = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
            '(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.9',
  };

  /// Convierte el HTML de un año en la lista de sorteos de ese estado/turno.
  List<Sorteo> parsear(String html, String estado, String turno) {
    final salida = <Sorteo>[];
    final vistos = <String>{};

    // Cada fila va del final de su etiqueta de apertura \`<li ...>\` hasta el
    // comienzo de la siguiente fila.
    final filas = _reFila.allMatches(html).toList();
    for (var i = 0; i < filas.length; i++) {
      final bloque = html.substring(
        filas[i].end,
        i + 1 < filas.length ? filas[i + 1].start : html.length,
      );

      final fecha = _reFecha.firstMatch(bloque);
      if (fecha == null) continue;

      final bolas = <String>[];
      for (final bola in _reBola.allMatches(bloque)) {
        final etiqueta = bola.group(0)!;
        final contenido = bola.group(1)!;
        if (!_reStandard.hasMatch(etiqueta)) continue;
        final valor = _reValor.firstMatch(contenido) ??
            _reValorSuelto.firstMatch(contenido);
        if (valor != null) bolas.add(valor.group(1)!);
      }
      if (bolas.length < 3) continue;

      final anio = int.tryParse(fecha.group(1)!);
      final mes = int.tryParse(fecha.group(2)!);
      final dia = int.tryParse(fecha.group(3)!);
      if (anio == null || mes == null || dia == null) continue;

      final fechaTexto =
          '\${_dos(dia)}/\${_dos(mes)}/\${_dos(anio % 100)}';
      if (!vistos.add(fechaTexto)) continue;

      salida.add(
        Sorteo(
          date: fechaTexto,
          state: estado,
          draw: turno,
          numbers: bolas.take(3).join('-'),
          fijos: <String>[
            '\${bolas[1]}\${bolas[2]}',
            '\${bolas[2]}\${bolas[1]}',
          ],
        ),
      );
    }
    return salida;
  }

  /// GET con reintentos. Devuelve \`null\` cuando la página no existe (404).
  Future<String?> descargarHtml(
    String url, {
    int reintentos = 3,
    Duration espera = const Duration(seconds: 30),
  }) async {
    var ultimoError = 'error desconocido';
    for (var intento = 1; intento <= reintentos; intento++) {
      try {
        final respuesta = await _cliente
            .get(Uri.parse(url), headers: _cabeceras)
            .timeout(espera);
        if (respuesta.statusCode == 404) return null;
        if (respuesta.statusCode >= 400) {
          throw Exception('HTTP \${respuesta.statusCode}');
        }
        return utf8.decode(respuesta.bodyBytes, allowMalformed: true);
      } on TimeoutException {
        ultimoError = 'timeout (\${espera.inSeconds}s)';
      } catch (error) {
        ultimoError = error.toString();
      }
      if (intento < reintentos) {
        await Future<void>.delayed(Duration(milliseconds: 1500 * intento));
      }
    }
    throw Exception(ultimoError);
  }

  void cerrar() => _cliente.close();

  static String _dos(int valor) => valor.toString().padLeft(2, '0');
}
