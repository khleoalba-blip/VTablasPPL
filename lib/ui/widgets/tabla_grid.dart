import 'package:flutter/material.dart';

import '../../logic/color_engine.dart';
import '../../logic/tabla_model.dart';

/// Pinta una [TablaExportable] en pantalla con el mismo aspecto que el PNG.
///
/// Tiene dos ejes de desplazamiento independientes y una barra vertical
/// siempre visible para que quede claro que hay más filas.
///
/// Con [modoPatron] encendido, las casillas que son un sorteo se pueden tocar
/// y las elegidas se marcan con un contorno. Todo lo demás sigue igual: los
/// mismos colores, el mismo zoom y el mismo refresco.
class TablaGrid extends StatefulWidget {
  const TablaGrid({
    super.key,
    required this.tabla,
    required this.zoom,
    this.modoPatron = false,
    this.seleccion = const <String>{},
    this.objetivo,
    this.onCelda,
    this.onCeldaLarga,
  });

  final TablaExportable tabla;
  final double zoom;
  final bool modoPatron;
  final Set<String> seleccion;

  /// Casilla marcada como objetivo (`aaaammdd|turno`).
  final String? objetivo;

  final ValueChanged<String>? onCelda;
  final ValueChanged<String>? onCeldaLarga;

  @override
  State<TablaGrid> createState() => _TablaGridState();
}

class _TablaGridState extends State<TablaGrid> {
  final ScrollController _vertical = ScrollController();
  final ScrollController _horizontal = ScrollController();

  /// Casillas ya construidas. Tocar una casilla no debe rehacer las otras mil.
  final Map<String, Widget> _memo = <String, Widget>{};
  TablaExportable? _tablaMemo;
  double _zoomMemo = 0;

  /// Filas ya construidas y la firma con la que se construyeron. Al marcar una
  /// casilla solo cambia la firma de su fila.
  final List<Widget?> _filasMemo = <Widget?>[];
  final List<String> _firmasFilas = <String>[];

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
    if (!identical(_tablaMemo, widget.tabla) || _zoomMemo != widget.zoom) {
      _memo.clear();
      _filasMemo
        ..clear()
        ..addAll(List<Widget?>.filled(widget.tabla.filas.length, null));
      _firmasFilas
        ..clear()
        ..addAll(List<String>.filled(widget.tabla.filas.length, ''));
      _tablaMemo = widget.tabla;
      _zoomMemo = widget.zoom;
    }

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
                for (var i = 0; i < widget.tabla.filas.length; i++)
                  _filaConstruida(i, alto),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Reusa la fila si nada de lo suyo cambió (mismas casillas elegidas).
  Widget _filaConstruida(int indice, double alto) {
    final celdas = widget.tabla.filas[indice];
    final firma = StringBuffer('${widget.modoPatron ? 1 : 0}');
    for (final celda in celdas) {
      final clave = celda.clave;
      if (clave == null) {
        firma.write('.');
      } else {
        firma.write(widget.seleccion.contains(clave) ? 's$clave' : 'n$clave');
        if (clave == widget.objetivo) firma.write('o');
      }
    }
    final texto = firma.toString();
    final guardada = _filasMemo[indice];
    if (guardada != null && _firmasFilas[indice] == texto) return guardada;

    final construida = Row(
      mainAxisSize: MainAxisSize.min,
      children: _fila(celdas, alto),
    );
    _filasMemo[indice] = construida;
    _firmasFilas[indice] = texto;
    return construida;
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
    final clave = celda.clave;
    final elegida = clave != null && widget.seleccion.contains(clave);
    final esObjetivo = clave != null && clave == widget.objetivo;
    final tocable = widget.modoPatron && clave != null;

    // Las casillas que son un sorteo se reusan entre rebuilds; las etiquetas
    // se reconstruyen, que son pocas.
    if (clave != null) {
      final llave = '$clave|${elegida ? 1 : 0}|${esObjetivo ? 1 : 0}|'
          '${tocable ? 1 : 0}|${celda.fondo?.toARGB32() ?? 0}|'
          '${celda.texto}|${celda.negrita ? 1 : 0}';
      final guardada = _memo[llave];
      if (guardada != null) return guardada;
      final construida =
          _construir(celda, ancho, alto, elegida, esObjetivo, tocable);
      _memo[llave] = construida;
      return construida;
    }

    return _construir(celda, ancho, alto, elegida, esObjetivo, tocable);
  }

  Widget _construir(
    CeldaTabla celda,
    double ancho,
    double alto,
    bool elegida,
    bool esObjetivo,
    bool tocable,
  ) {
    final fondo = celda.fondo ?? Colors.white;
    final colorTexto = celda.colorTexto ??
        (ColorEngine.esClaro(fondo) ? const Color(0xFF111111) : Colors.white);
    final clave = celda.clave;

    // Sobre un fondo oscuro el azul no se ve: el indicador se pinta claro.
    final anillo = esObjetivo
        ? const Color(0xFFF59E0B)
        : (fondo.computeLuminance() < 0.45
            ? const Color(0xFF7DD3FC)
            : const Color(0xFF0E63C4));

    Border? borde;
    if (esObjetivo) {
      borde = Border.all(color: anillo, width: 2.4);
    } else if (elegida) {
      borde = Border.all(color: anillo, width: 2.2);
    } else if (celda.borde) {
      borde = Border.all(color: const Color(0xFF2B2B2B), width: 0.6);
    }

    final caja = Container(
      width: ancho,
      height: alto,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fondo, border: borde),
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

    if (clave == null) return caja;
    // En modo patrón se toca para elegir la casilla; fuera de él, mantenerla
    // pulsada abre el menú de color. Las dos cosas pueden convivir.
    final conToque = tocable;
    final conLarga = widget.onCeldaLarga != null;
    if (!conToque && !conLarga) return caja;

    return GestureDetector(
      // En modo patrón la casilla se busca por su clave de patrón; fuera de
      // él solo responde a la pulsación larga (el menú de color).
      key: ValueKey<String>('${conToque ? 'patron' : 'color'}-$clave'),
      behavior: HitTestBehavior.opaque,
      onTap: conToque ? () => widget.onCelda?.call(clave) : null,
      onLongPress: conLarga ? () => widget.onCeldaLarga?.call(clave) : null,
      child: Stack(
        children: <Widget>[
          caja,
          if (esObjetivo)
            Positioned(
              top: 1,
              right: 1,
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                  color: Color(0xFFF59E0B),
                  shape: BoxShape.circle,
                ),
              ),
            )
          else if (elegida)
            Positioned(
              top: 1,
              right: 1,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: anillo,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
