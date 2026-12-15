import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:excel/excel.dart';

import '../logic/tabla_model.dart';

/// Exporta cualquier [TablaExportable] a XLSX respetando celdas combinadas,
/// colores de fondo y color de texto.
Uint8List exportarTablaXlsx(TablaExportable tabla) {
  final excel = Excel.createExcel();
  try {
    excel.rename('Sheet1', 'Resumen');
  } catch (_) {
    // Si la hoja por defecto tiene otro nombre, simplemente creamos la nuestra.
  }
  final hoja = excel['Resumen'];

  for (var columna = 0; columna < tabla.anchos.length; columna++) {
    hoja.setColumnWidth(columna, (tabla.anchos[columna] / 6.2).clamp(6, 40));
  }

  for (var fila = 0; fila < tabla.filas.length; fila++) {
    hoja.setRowHeight(fila, tabla.altoFila * 0.72);

    var columna = 0;
    for (final celda in tabla.filas[fila]) {
      final inicio = columna;
      final fin = columna + celda.span - 1;

      final destino = hoja.cell(
        CellIndex.indexByColumnRow(columnIndex: inicio, rowIndex: fila),
      );
      if (celda.texto.isNotEmpty) {
        destino.value = TextCellValue(celda.texto);
      }

      final fondo = celda.fondo;
      final colorTexto = celda.colorTexto;
      destino.cellStyle = CellStyle(
        bold: celda.negrita,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        backgroundColorHex: fondo == null
            ? ExcelColor.none
            : ExcelColor.fromHexString(_hexArgb(fondo)),
        fontColorHex: colorTexto == null
            ? ExcelColor.black
            : ExcelColor.fromHexString(_hexArgb(colorTexto)),
      );

      if (fin > inicio) {
        hoja.merge(
          CellIndex.indexByColumnRow(columnIndex: inicio, rowIndex: fila),
          CellIndex.indexByColumnRow(columnIndex: fin, rowIndex: fila),
        );
      }
      columna += celda.span;
    }
  }

  final bytes = excel.encode();
  if (bytes == null) {
    throw Exception('No se pudo generar el Excel.');
  }
  return Uint8List.fromList(bytes);
}

String _hexArgb(Color color) =>
    color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
