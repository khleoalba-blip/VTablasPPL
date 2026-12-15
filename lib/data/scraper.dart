import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/sorteo.dart';

/// Lee los resultados desde las páginas públicas de LotteryCorner.
///
/// No hay login: el HTML del historial anual ya trae todos los sorteos.
/// Cada sorteo se publica así:
///
/// ```html
/// <li class="lgh-row">
///   <time dateTime="2025-12-31" ...>Wednesday, December 31, 2025</time>
///   <ul class="lsp-balls">
///     <li class="lcp-ball lsp-ball" data-ball="standard" aria-label="4">…
///     <li class="lcp-ball lsp-ball" data-ball="fireball" ...>…
/// ```
///
/// Solo se toman las bolas `standard`; la Fire Ball no forma parte del número.
class ScraperLotteryCorner {
  ScraperLotteryCorner({http.Client? cliente})
      : _cliente = cliente ?? http.Client();

  final http.Client _cliente;

  static const String _marcadorFila = '<li class="lgh-row"';
  static final RegExp _reFecha =
      RegExp(r'<time[^>]*dateTime="(\d{4})-(\d{2})-(\d{2})"');
  static final RegExp _reBola =
      RegExp(r'<li class="[^"]*lcp-ball[^"]*"[^>]*>');
  static final RegExp _reValor = RegExp(r'aria-label="(\d)"');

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
    final bloques = html.split(_marcadorFila);
    for (var i = 1; i < bloques.length; i++) {
      var bloque = bloques[i];
      final siguiente = bloque.indexOf(_marcadorFila);
      if (siguiente >= 0) bloque = bloque.substring(0, siguiente);

      final fecha = _reFecha.firstMatch(bloque);
      if (fecha == null) continue;

      final bolas = <String>[];
      for (final etiqueta in _reBola.allMatches(bloque)) {
        final tag = etiqueta.group(0) ?? '';
        if (!tag.contains('data-ball="standard"')) continue;
        final valor = _reValor.firstMatch(tag);
        if (valor != null) bolas.add(valor.group(1)!);
      }
      if (bolas.length < 3) continue;

      final anio = int.tryParse(fecha.group(1)!);
      final mes = int.tryParse(fecha.group(2)!);
      final dia = int.tryParse(fecha.group(3)!);
      if (anio == null || mes == null || dia == null) continue;

      final fechaTexto =
          '${_dos(dia)}/${_dos(mes)}/${_dos(anio % 100)}';
      if (!vistos.add(fechaTexto)) continue;

      salida.add(
        Sorteo(
          date: fechaTexto,
          state: estado,
          draw: turno,
          numbers: bolas.take(3).join('-'),
          fijos: <String>[
            '${bolas[1]}${bolas[2]}',
            '${bolas[2]}${bolas[1]}',
          ],
        ),
      );
    }
    return salida;
  }

  /// GET con reintentos. Devuelve `null` cuando la página no existe (404).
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
          throw Exception('HTTP ${respuesta.statusCode}');
        }
        return utf8.decode(respuesta.bodyBytes, allowMalformed: true);
      } on TimeoutException {
        ultimoError = 'timeout (${espera.inSeconds}s)';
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
