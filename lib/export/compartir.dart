import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Guarda bytes en la carpeta temporal de la app y devuelve el archivo.
Future<File> archivoTemporal(String nombre, Uint8List bytes) async {
  final dir = await getTemporaryDirectory();
  final archivo = File('${dir.path}${Platform.pathSeparator}$nombre');
  await archivo.writeAsBytes(bytes, flush: true);
  return archivo;
}

/// Abre la hoja de compartir del sistema con el archivo adjunto.
Future<void> compartirArchivo(File archivo, {String? texto}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: <XFile>[XFile(archivo.path)],
      text: texto,
      subject: texto,
      title: texto,
    ),
  );
}
