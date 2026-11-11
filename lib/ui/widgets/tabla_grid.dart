import 'package:flutter/material.dart';

import '../../logic/color_engine.dart';
import '../../logic/tabla_model.dart';

/// Pinta una [TablaExportable] en pantalla con el mismo aspecto que el PNG.
///
/// Tiene dos ejes de desplazamiento independientes y una barra vertical
/// siempre visible para que quede claro que hay más filas.
class TablaGrid extends StatefulWidget {
  const TablaGrid({
    super.key,
    required this.tabla,
    required this.zoom,
  });

  final TablaExportable tabla;
  final double zoom;

  @override
  State<TablaGrid> createState() => _TablaGridState();
}

class _TablaGridState extends State<TablaGrid> {
  final ScrollController _vertical = ScrollController();
  final ScrollController _horizontal = ScrollController();

  @override
  void didUpdateWidget(covariant TablaGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Al cambiar de filtro o de vista, la tabla vuelve al inicio.
    if (!identical(oldWidget.tabla, widget.tabla)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_vertical.hasClients) _vertical.jumpTo(0);
        if (_horizontal.hasClients) _horizontal.jumpTo(0);
      });
    }
  }

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alto = widget.tabla.altoFila * widget.zoom;

    return Scrollbar(
      controller: _vertical,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _vertical,
        child: SingleChildScrollView(
          controller: _horizontal,
          scrollDirection: Axis.horizontal,
          child: RepaintBoundary(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final fila in widget.tabla.filas)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: _fila(fila, alto),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _fila(List<CeldaTabla> celdas, double alto) {
    final widgets = <Widget>[];
    var columna = 0;
    for (final celda in celdas) {
      var ancho = 0.0;
      for (var k = 0; k < celda.span; k++) {
        if (columna + k < widget.tabla.anchos.length) {
          ancho += widget.tabla.anchos[columna + k];
        }
      }
      widgets.add(_celda(celda, ancho * widget.zoom, alto));
      columna += celda.span;
    }
    return widgets;
  }

  Widget _celda(CeldaTabla celda, double ancho, double alto) {
    final fondo = celda.fondo ?? Colors.white;
    final colorTexto = celda.colorTexto ??
        (ColorEngine.esClaro(fondo) ? const Color(0xFF111111) : Colors.white);

    return Container(
      width: ancho,
      height: alto,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fondo,
        border: celda.borde
            ? Border.all(color: const Color(0xFF2B2B2B), width: 0.6)
            : null,
      ),
      child: celda.texto.isEmpty
          ? null
          : Padding(
              padding: EdgeInsets.symmetric(horizontal: 1 * widget.zoom),
              child: Text(
                celda.texto,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: (11 * widget.zoom).clamp(7.5, 22),
                  color: colorTexto,
                  fontWeight:
                      celda.negrita ? FontWeight.bold : FontWeight.w500,
                  height: 1.1,
                ),
              ),
            ),
    );
  }
}
