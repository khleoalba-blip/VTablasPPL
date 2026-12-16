/// Fuentes y parseo de las adivinanzas que se actualizan desde la web.
///
/// Réplica de los scripts `core/adivinanza.py`, `numero_suerte.py`, etc. del
/// proyecto original: se descarga la página, se toma el bloque `<summary>`
/// (o los párrafos, en el caso de la adivinanza) y se guarda con la fecha.
library;

class FuenteExtra {
  const FuenteExtra({
    required this.clave,
    required this.titulo,
    required this.url,
    this.tipo = 'summary',
  });

  final String clave;
  final String titulo;
  final String url;

  /// `summary` = bloque `<summary>` dentro de la entrada.
  /// `adivinanza` = párrafos con "Probabilidad:" y "Palabras claves:".
  /// `pronostico` = `<article>` de la portada que contiene "Pronosticando".
  final String tipo;
}

const List<FuenteExtra> fuentesExtra = <FuenteExtra>[
  FuenteExtra(
    clave: 'adivinanza',
    titulo: 'Adivinanza',
    url: 'https://bolitadivinanza.com/adivinanza/',
    tipo: 'adivinanza',
  ),
  FuenteExtra(
    clave: 'pronostico',
    titulo: 'Pronóstico',
    url: 'https://bolitadivinanza.com/',
    tipo: 'pronostico',
  ),
  FuenteExtra(
    clave: 'numeros_suerte',
    titulo: 'Número de la suerte',
    url: 'https://bolitadivinanza.com/numeros-de-la-suerte-%f0%9f%8d%80/',
  ),
  FuenteExtra(
    clave: 'coti_chiquita',
    titulo: 'La Coti Chiquita',
    url: 'https://bolitadivinanza.com/la-coti-chiquita/',
  ),
  FuenteExtra(
    clave: 'los_pasos',
    titulo: 'Los Pasos',
    url: 'https://bolitadivinanza.com/los-pasos/',
  ),
  FuenteExtra(
    clave: 'miami_fla',
    titulo: 'Miami Fla',
    url: 'https://bolitadivinanza.com/miami-fla/',
  ),
  FuenteExtra(
    clave: 'otras_adivinanzas',
    titulo: 'Otras adivinanzas',
    url: 'https://bolitadivinanza.com/otras-adivinanzas/',
  ),
];

class ExtraParseado {
  const ExtraParseado({
    required this.fecha,
    required this.texto,
    this.imagenUrl,
  });

  final String fecha;
  final String texto;
  final String? imagenUrl;
}

/// Convierte el HTML de una de esas páginas en texto plano.
ExtraParseado? parsearExtra(FuenteExtra fuente, String html) {
  final imagen = _imagenPrincipal(html);

  final resultado = switch (fuente.tipo) {
    'adivinanza' => _parsearAdivinanza(html),
    'pronostico' => _parsearPronostico(html),
    _ => _parsearSummary(html),
  };
  if (resultado == null || imagen == null) return resultado;
  return ExtraParseado(
    fecha: resultado.fecha,
    texto: resultado.texto,
    imagenUrl: imagen,
  );
}

String? _imagenPrincipal(String html) {
  final etiqueta = RegExp(
    r'<img[^>]*class="[^"]*wp-post-image[^"]*"[^>]*>',
    caseSensitive: false,
  ).firstMatch(html);
  if (etiqueta == null) return null;

  final src = RegExp(r'src="([^"]+)"').firstMatch(etiqueta.group(0)!);
  return src?.group(1);
}

ExtraParseado? _parsearSummary(String html) {
  final match = RegExp(r'<summary[^>]*>(.*?)</summary>', dotAll: true)
      .firstMatch(html);
  if (match == null) return null;

  final texto = _aTexto(match.group(1)!);
  if (texto.isEmpty) return null;

  return ExtraParseado(
    fecha: _fechaDePagina(html) ?? _fechaEn(texto) ?? _hoy(),
    texto: texto,
  );
}

/// Busca la fecha en los primeros párrafos de la página (donde el sitio la
/// publica), no solo dentro del `<summary>`.
String? _fechaDePagina(String html) {
  final parrafos = RegExp(r'<p[^>]*>(.*?)</p>', dotAll: true)
      .allMatches(html)
      .map((m) => _aTexto(m.group(1)!))
      .take(12);

  for (final parrafo in parrafos) {
    final fecha = _fechaEn(parrafo);
    if (fecha != null) return fecha;
  }
  return null;
}

ExtraParseado? _parsearPronostico(String html) {
  final articulos = RegExp(
    r'<article[^>]*class="[^"]*entry-card[^"]*"[^>]*>(.*?)</article>',
    dotAll: true,
  ).allMatches(html);

  for (final articulo in articulos) {
    final cuerpo = articulo.group(1)!;
    if (!cuerpo.contains('Pronosticando')) continue;
    final summary =
        RegExp(r'<summary[^>]*>(.*?)</summary>', dotAll: true).firstMatch(cuerpo);
    if (summary == null) continue;
    final texto = _aTexto(summary.group(1)!);
    if (texto.isEmpty) continue;
    return ExtraParseado(fecha: _fechaEn(texto) ?? _hoy(), texto: texto);
  }
  return null;
}

ExtraParseado? _parsearAdivinanza(String html) {
  final parrafos = <String>[
    for (final m in RegExp(r'<p[^>]*>(.*?)</p>', dotAll: true).allMatches(html))
      _aTexto(m.group(1)!),
  ].where((p) => p.isNotEmpty).toList();

  final probabilidad =
      parrafos.where((p) => p.startsWith('Probabilidad:')).toList();
  final claves =
      parrafos.where((p) => p.startsWith('Palabras claves:')).toList();
  if (probabilidad.isEmpty && claves.isEmpty) return null;

  // El sitio puede no publicar "Palabras claves": en ese caso se toman los
  // párrafos con texto real (se descartan los de solo emojis o navegación).
  final adivinanzas = parrafos
      .where(_esTextoUtil)
      .where((p) => !p.startsWith('Probabilidad:'))
      .where((p) => !p.startsWith('Palabras claves:'))
      .where((p) => !p.contains('Probabilidad y Adivinanzas'))
      .where((p) => !p.contains('Sin resultados'))
      .where((p) => !p.contains('Bolita Adivinanza'))
      .take(2);

  final texto = <String>[
    if (probabilidad.isNotEmpty) probabilidad.first,
    if (claves.isNotEmpty) claves.first,
    ...adivinanzas,
  ].join('\n');

  return ExtraParseado(
    fecha: _fechaEn(parrafos.take(6).join(' ')) ?? _hoy(),
    texto: texto,
  );
}

bool _esTextoUtil(String parrafo) {
  if (parrafo.length > 600) return false;
  final letras =
      RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñ]').allMatches(parrafo).length;
  return letras >= 8;
}

String _aTexto(String html) {
  var texto = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(
        RegExp(r'</(p|div|li|summary|h\d|tr)>', caseSensitive: false),
        '\n',
      )
      .replaceAll(RegExp(r'<[^>]+>'), '');

  texto = _entidades(texto);
  texto = texto.replaceAll(RegExp(r'[ \t]+'), ' ');
  texto = texto.replaceAll(RegExp(r'\n[ \t]+'), '\n');
  texto = texto.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return texto.trim();
}

String _entidades(String texto) {
  const mapa = <String, String>{
    '&nbsp;': ' ',
    '&amp;': '&',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&#039;': "'",
    '&#8217;': '’',
    '&#8216;': '‘',
    '&#8211;': '–',
    '&#8212;': '—',
    '&#8230;': '…',
  };

  var salida = texto;
  mapa.forEach((clave, valor) {
    salida = salida.replaceAll(clave, valor);
  });
  salida = salida.replaceAllMapped(
    RegExp(r'&#(\d+);'),
    (m) => String.fromCharCode(int.tryParse(m.group(1)!) ?? 63),
  );
  return salida;
}

String? _fechaEn(String texto) {
  final normal = RegExp(r'(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})').firstMatch(texto);
  if (normal != null) {
    final dia = normal.group(1)!.padLeft(2, '0');
    final mes = normal.group(2)!.padLeft(2, '0');
    final anio = normal.group(3)!;
    return '$dia/$mes/${anio.substring(anio.length - 2)}';
  }

  final larga = RegExp(
    r'(\d{1,2})\s+de\s+([a-zA-Záéíóú]+)\s+de\s+(\d{4})',
    caseSensitive: false,
  ).firstMatch(texto);
  if (larga == null) return null;

  const meses = <String, int>{
    'enero': 1,
    'febrero': 2,
    'marzo': 3,
    'abril': 4,
    'mayo': 5,
    'junio': 6,
    'julio': 7,
    'agosto': 8,
    'septiembre': 9,
    'setiembre': 9,
    'octubre': 10,
    'noviembre': 11,
    'diciembre': 12,
  };
  final mes = meses[larga.group(2)!.toLowerCase()];
  if (mes == null) return null;
  final anio = larga.group(3)!;
  return '${larga.group(1)!.padLeft(2, '0')}/'
      '${mes.toString().padLeft(2, '0')}/${anio.substring(2)}';
}

String _hoy() {
  final ahora = DateTime.now();
  return '${ahora.day.toString().padLeft(2, '0')}/'
      '${ahora.month.toString().padLeft(2, '0')}/'
      '${ahora.year.toString().substring(2)}';
}
