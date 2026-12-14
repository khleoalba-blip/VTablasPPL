/// PDF mínimo de imágenes: una imagen RGB por página.
///
/// No entra ninguna dependencia nueva: los píxeles se comprimen con zlib (lo
/// que el PDF espera en `FlateDecode`) y se arma el archivo a mano. Alcanza
/// para exportar una tabla o un patrón cuando no entra en una sola imagen.
library;

import 'dart:convert' show latin1;
import 'dart:io' show ZLibCodec;
import 'dart:typed_data';

/// Una hoja del PDF: la imagen ya en RGB y comprimida con zlib.
class HojaRgb {
  const HojaRgb({required this.ancho, required this.alto, required this.rgb});

  final int ancho;
  final int alto;

  /// Los píxeles RGB comprimidos (lo que pide `FlateDecode`).
  final List<int> rgb;
}

/// Pasa de RGBA sin comprimir a RGB comprimido con zlib.
List<int> comprimirRgb(Uint8List rgba) {
  final pixeles = rgba.length ~/ 4;
  final rgb = Uint8List(pixeles * 3);
  for (var i = 0, j = 0, k = 0; i < pixeles; i++, j += 4, k += 3) {
    rgb[k] = rgba[j];
    rgb[k + 1] = rgba[j + 1];
    rgb[k + 2] = rgba[j + 2];
  }
  return ZLibCodec(level: 6).encode(rgb);
}

/// Arma un PDF con una imagen por página. Cada página mide [anchoPt] de ancho
/// y el alto que le toca a su imagen para no deformarla.
Uint8List pdfDeHojas(List<HojaRgb> hojas, {double anchoPt = 595.0}) {
  final out = BytesBuilder(copy: false);
  final offsets = <int>[];

  void texto(String s) => out.add(latin1.encode(s));

  void objeto(String cuerpo) {
    offsets.add(out.length);
    texto('${offsets.length} 0 obj\n$cuerpo\nendobj\n');
  }

  texto('%PDF-1.4\n');
  out.add(<int>[0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);

  final cantidad = hojas.length;
  objeto('<< /Type /Catalog /Pages 2 0 R >>');
  final kids = <String>[
    for (var i = 0; i < cantidad; i++) '${3 + i * 3} 0 R',
  ].join(' ');
  objeto('<< /Type /Pages /Kids [$kids] /Count $cantidad >>');

  for (var i = 0; i < cantidad; i++) {
    final hoja = hojas[i];
    final altoPt = anchoPt * hoja.alto / hoja.ancho;
    final altoTexto = altoPt.toStringAsFixed(2);
    final anchoTexto = anchoPt.toStringAsFixed(2);
    objeto(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $anchoTexto $altoTexto] '
      '/Resources << /XObject << /Im0 ${5 + i * 3} 0 R >> >> '
      '/Contents ${4 + i * 3} 0 R >>',
    );
    final contenido = 'q $anchoTexto 0 0 $altoTexto 0 0 cm /Im0 Do Q';
    offsets.add(out.length);
    texto('${4 + i * 3} 0 obj\n<< /Length ${contenido.length} >>\n'
        'stream\n$contenido\nendstream\nendobj\n');
    offsets.add(out.length);
    texto('${5 + i * 3} 0 obj\n<< /Type /XObject /Subtype /Image '
        '/Width ${hoja.ancho} /Height ${hoja.alto} /ColorSpace /DeviceRGB '
        '/BitsPerComponent 8 /Filter /FlateDecode /Length ${hoja.rgb.length} >>\n'
        'stream\n');
    out.add(hoja.rgb);
    texto('\nendstream\nendobj\n');
  }

  final inicioXref = out.length;
  texto('xref\n0 ${offsets.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    texto('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  texto('trailer\n<< /Size ${offsets.length + 1} /Root 1 0 R >>\n'
      'startxref\n$inicioXref\n%%EOF\n');
  return out.toBytes();
}
