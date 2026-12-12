import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../export/compartir.dart';
import '../export/imagen_tabla.dart';
import '../export/patron_png.dart';
import '../logic/color_engine.dart';
import '../logic/patron_tabla.dart';
import '../state/app_state.dart';

const Color _acento = Color(0xFF0E63C4);
const Color _tinta = Color(0xFF0F172A);
const Color _gris = Color(0xFF64748B);
const Color _borde = Color(0xFFE2E8F0);
const Color _fondoSuave = Color(0xFFF8FAFC);
const Color _ambar = Color(0xFFB45309);
const Color _ambarClaro = Color(0xFFFFF7E6);

/// Ventana de resultados del patrón: arriba el dibujo, abajo sus apariciones
/// de la más nueva a la más vieja.
///
/// En cada aparición se ven los fijos de toda la ventana —las casillas del
/// patrón con su color y el resto en blanco— y lo que salió en el objetivo.
class PatronResultadosPage extends StatefulWidget {
  const PatronResultadosPage({
    super.key,
    required this.state,
    required this.patron,
    required this.indices,
    this.filtros = FiltrosPatron.nada,
  });

  final AppState state;
  final PatronTabla patron;
  final Map<String, Map<int, Map<String, String>>> indices;
  final FiltrosPatron filtros;

  @override
  State<PatronResultadosPage> createState() => _PatronResultadosPageState();
}

class _PatronResultadosPageState extends State<PatronResultadosPage> {
  List<CoincidenciaPatron> _coincidencias = const <CoincidenciaPatron>[];
  int _sorteos = 0;

  @override
  void initState() {
    super.initState();
    _buscar();
  }

  void _buscar() {
    final estado = widget.patron.estado;
    _sorteos = widget.state.datos.where((s) => s.state == estado).length;
    _coincidencias = buscarPatron(
      indices: widget.indices,
      patron: widget.patron,
      filtros: widget.filtros,
    );
  }

  @override
  Widget build(BuildContext context) {
    final patron = widget.patron;

    return Scaffold(
      backgroundColor: _fondoSuave,
      appBar: AppBar(
        title: const Text('Patrón encontrado'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _tinta,
        actions: <Widget>[
          IconButton(
            onPressed: _exportar,
            icon: const Icon(Icons.ios_share, size: 20),
            tooltip: 'Exportar PNG',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: <Widget>[
          _cabecera(patron),
          const SizedBox(height: 12),
          if (_coincidencias.isEmpty)
            _sinResultados()
          else ...<Widget>[
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'De la más nueva a la más vieja',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _gris,
                    ),
                  ),
                ),
                Text(
                  '${_coincidencias.length} apariciones',
                  style: const TextStyle(fontSize: 11, color: _gris),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final coincidencia in _coincidencias) ...<Widget>[
              _tarjetaCoincidencia(patron, coincidencia),
              const SizedBox(height: 10),
            ],
            if (_coincidencias.length >= 500)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Se muestran las 500 apariciones más recientes.',
                  style: TextStyle(fontSize: 10.5, color: _gris),
                ),
              ),
          ],
        ],
      ),
    );
  }

  // --- exportación ---------------------------------------------------------

  Future<void> _exportar() async {
    final mensajero = ScaffoldMessenger.of(context);
    final tabla = tablaDePatron(
      patron: widget.patron,
      coincidencias: _coincidencias,
      indices: widget.indices,
      etiquetaFiltros: widget.filtros.etiquetas.join(' · '),
    );

    mensajero.showSnackBar(const SnackBar(
      duration: Duration(seconds: 3),
      content: Text('Generando imagen…'),
    ));
    try {
      final bytes = await renderizarTablaPng(tabla);
      final nombre = 'patron_${widget.patron.estado}_'
          '${widget.patron.cantidad}.png';
      final archivo = await archivoTemporal(nombre, bytes);
      await compartirArchivo(
        archivo,
        texto: 'Patrón ${nombreEstado(widget.patron.estado)} · '
            '${_coincidencias.length} apariciones',
      );
    } catch (error) {
      mensajero.showSnackBar(SnackBar(
        duration: const Duration(seconds: 3),
        content: Text('No se pudo generar la imagen: $error'),
      ));
    }
  }

  // --- cabecera ------------------------------------------------------------

  Widget _cabecera(PatronTabla patron) {
    final desde = formatearOrden(patron.origen.first.orden);
    final hasta = formatearOrden(patron.origen.last.orden);
    final indice = widget.indices[patron.estado] ?? const <int, Map<String, String>>{};
    final ventana = _ventanaDePatron(patron);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Patrón dibujado',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _tinta,
                  ),
                ),
              ),
              _pastilla('${patron.cantidad} casillas'),
              const SizedBox(width: 6),
              _pastilla(patron.estado),
            ],
          ),
          const SizedBox(height: 10),
          RejillaPatron(
            indice: indice,
            domingo: ventana.$1,
            semanas: ventana.$2,
            turnos: patron.turnos,
            claves: <String>{
              for (final celda in patron.origen)
                '${celda.orden}|${celda.turno}',
            },
            objetivo: patron.objetivo == null
                ? null
                : '${patron.objetivo!.orden}|${patron.objetivo!.turno}',
            colorDe: widget.state.colorDe,
          ),
          const SizedBox(height: 10),
          Text(
            'Dibujo original: $desde → $hasta · turnos '
            '${patron.turnos.join(', ')}',
            style: const TextStyle(fontSize: 10.5, color: _gris),
          ),
          if (patron.objetivo != null) ...<Widget>[
            const SizedBox(height: 3),
            Text(
              'Objetivo: ${patron.objetivo!.fijo.isEmpty ? 'casilla vacía' : patron.objetivo!.fijo}'
              ' · ${formatearOrden(patron.objetivo!.orden)} '
              '${patron.objetivo!.turno} (no entra en la comparación)',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: _ambar,
              ),
            ),
          ],
          const SizedBox(height: 3),
          Text(
            widget.filtros.resumen,
            style: const TextStyle(fontSize: 10.5, height: 1.35, color: _gris),
          ),
          if (widget.filtros.activo) ...<Widget>[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final etiqueta in widget.filtros.etiquetas)
                  _pastilla(etiqueta),
              ],
            ),
          ],
          const SizedBox(height: 3),
          const Text(
            'Se busca por la distancia entre las casillas: no exige caer en el '
            'mismo día de la semana ni en el mismo mes.',
            style: TextStyle(fontSize: 10.5, height: 1.35, color: _gris),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '${_coincidencias.length}',
                style: const TextStyle(
                  fontSize: 26,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: _acento,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    _coincidencias.length == 1 ? 'aparición' : 'apariciones',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _tinta),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.filtros.global
                    ? 'en ${widget.indices.values.fold<int>(0, (a, m) => a + m.length)} días'
                    : 'en $_sorteos sorteos',
                style: const TextStyle(fontSize: 11, color: _gris),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.info_outline, size: 13, color: Color(0xFFB45309)),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Que el dibujo se repita es un hecho histórico: no cambia '
                    'la probabilidad del próximo sorteo. Sirve para estudiar '
                    'cómo se comportó la serie, no para asegurar un resultado.',
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.35,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pastilla(String texto) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFBFDBFE)),
        ),
        child: Text(
          texto,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1D4ED8),
          ),
        ),
      );

  Widget _sinResultados() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borde),
        ),
        child: const Column(
          children: <Widget>[
            Icon(Icons.search_off, size: 30, color: _gris),
            SizedBox(height: 8),
            Text(
              'Este dibujo no se repite en el historial.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: _tinta),
            ),
            SizedBox(height: 4),
            Text(
              'Probá con menos casillas, con filtros más flexibles o con otra '
              'lotería.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: _gris),
            ),
          ],
        ),
      );

  // --- una aparición -------------------------------------------------------

  Widget _tarjetaCoincidencia(
    PatronTabla patron,
    CoincidenciaPatron coincidencia,
  ) {
    final indice = widget.indices[coincidencia.estado] ??
        const <int, Map<String, String>>{};
    final ventana = _ventanaDeCoincidencia(patron, coincidencia);
    final objetivo = coincidencia.objetivoTurno == null ||
            coincidencia.ordenObjetivo == null
        ? null
        : '${coincidencia.ordenObjetivo}|${coincidencia.objetivoTurno}';

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.gesture, size: 13, color: _acento),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  coincidencia.rango,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _tinta,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _pastilla(coincidencia.serie),
            ],
          ),
          const SizedBox(height: 6),
          RejillaPatron(
            indice: indice,
            domingo: ventana.$1,
            semanas: ventana.$2,
            turnos: coincidencia.turnos,
            claves: coincidencia.claves,
            objetivo: objetivo,
            colorDe: widget.state.colorDe,
          ),
          if (coincidencia.objetivoTurno != null) ...<Widget>[
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                const Icon(Icons.my_location, size: 11, color: _ambar),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    coincidencia.objetivoFijo == null ||
                            coincidencia.objetivoFijo!.isEmpty
                        ? 'Objetivo: vacío · ${coincidencia.objetivoTurno} '
                            '${formatearOrden(coincidencia.ordenObjetivo ?? 0)}'
                        : 'Objetivo: ${coincidencia.objetivoFijo} · '
                            '${coincidencia.objetivoTurno} '
                            '${formatearOrden(coincidencia.ordenObjetivo ?? 0)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: _ambar,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Domingo de la semana del primer día del dibujo menos una semana.
(DateTime, int) _ventanaDePatron(PatronTabla patron) {
  final primero = sumarDias(fechaDeOrden(patron.origen.first.orden), patron.diasMin);
  final ultimo = sumarDias(fechaDeOrden(patron.origen.first.orden), patron.diasMax);
  return _ventana(primero, ultimo, extra: 1);
}

/// La ventana de una aparición: una semana por encima y una por debajo.
(DateTime, int) _ventanaDeCoincidencia(
  PatronTabla patron,
  CoincidenciaPatron coincidencia,
) {
  final base = fechaDeOrden(coincidencia.ordenAncla);
  return _ventana(
    sumarDias(base, patron.diasMin),
    sumarDias(base, patron.diasMax),
    extra: 1,
  );
}

(DateTime, int) _ventana(DateTime primero, DateTime ultimo, {int extra = 1}) {
  final domingo = DateTime(
    primero.year,
    primero.month,
    primero.day - (primero.weekday % 7),
  );
  final inicio = sumarDias(domingo, -7 * extra);
  final fin = sumarDias(ultimo, 7 * extra);
  final semanas = (diasEntre(inicio, fin) ~/ 7) + 1;
  return (inicio, semanas);
}

/// El dibujo dentro de su marco de semanas: una fila por semana y siete
/// columnas por turno, con todos los fijos de la ventana.
///
/// Solo las casillas del patrón llevan color; el objetivo se marca en ámbar y
/// el resto queda en blanco.
class RejillaPatron extends StatelessWidget {
  const RejillaPatron({
    super.key,
    required this.indice,
    required this.domingo,
    required this.semanas,
    required this.turnos,
    required this.claves,
    required this.colorDe,
    this.objetivo,
  });

  final Map<int, Map<String, String>> indice;
  final DateTime domingo;
  final int semanas;
  final List<String> turnos;
  final Set<String> claves;
  final Color? Function(String) colorDe;
  final String? objetivo;

  @override
  Widget build(BuildContext context) {
    if (semanas > 10) return _listaCasillas();

    return LayoutBuilder(
      builder: (context, limites) {
        // Las casillas se achican para que entren los turnos del patrón: con
        // tres bloques de siete días no puede quedar nada fuera de la tarjeta.
        final disponible =
            limites.maxWidth.isFinite ? limites.maxWidth : 330.0;
        final hueco = 8.0 * (turnos.length - 1);
        final lado = ((disponible - 26 - hueco) / (7 * turnos.length))
            .clamp(9.0, 24.0);
        final alto = lado * 0.95;
        final fuente = lado >= 20
            ? 9.5
            : (lado >= 17
                ? 8.5
                : (lado >= 13 ? 7.5 : 6.5));

        final filas = <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(width: 26),
              for (var i = 0; i < turnos.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 8),
                SizedBox(
                  width: lado * 7,
                  child: Text(
                    turnos[i],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: _acento,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
        ];

        for (var semana = 0; semana < semanas; semana++) {
          final domingoFila = sumarDias(domingo, semana * 7);
          filas.add(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 26,
                  child: Text(
                    nombreMes(domingoFila.month).substring(0, 3).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                      color: _gris,
                    ),
                  ),
                ),
                for (var t = 0; t < turnos.length; t++) ...<Widget>[
                  if (t > 0) const SizedBox(width: 8),
                  for (var d = 0; d < 7; d++)
                    _casilla(
                      sumarDias(domingoFila, d),
                      turnos[t],
                      lado,
                      alto,
                      fuente,
                    ),
                ],
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: filas,
        );
      },
    );
  }

  Widget _casilla(
    DateTime fecha,
    String turno,
    double lado,
    double alto,
    double fuente,
  ) {
    final orden = ordenDeFecha(fecha);
    final clave = '$orden|$turno';
    final fijo = indice[orden]?[turno];
    final esPatron = claves.contains(clave);
    final esObjetivo = clave == objetivo;
    final colorRegla = fijo == null ? null : colorDe(fijo);

    final fondo = esPatron
        ? (colorRegla ?? const Color(0xFFEFF6FF))
        : (esObjetivo ? _ambarClaro : Colors.white);
    final borde = esObjetivo
        ? const Border.fromBorderSide(
            BorderSide(color: Color(0xFFF59E0B), width: 1.6),
          )
        : (esPatron
            ? const Border.fromBorderSide(
                BorderSide(color: _acento, width: 1.3),
              )
            : const Border.fromBorderSide(
                BorderSide(color: Color(0xFFEDF2F7), width: 0.6),
              ));

    Color texto;
    if (esPatron) {
      texto = ColorEngine.esClaro(fondo)
          ? const Color(0xFF111111)
          : Colors.white;
    } else if (esObjetivo) {
      texto = _ambar;
    } else {
      texto = _gris;
    }

    return Container(
      width: lado,
      height: alto,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fondo, border: borde),
      child: (fijo == null || fijo.isEmpty)
          ? null
          : Text(
              fijo,
              style: TextStyle(
                fontSize: fuente,
                fontWeight:
                    esPatron || esObjetivo ? FontWeight.w700 : FontWeight.w500,
                color: texto,
              ),
            ),
    );
  }

  /// Para dibujos que abarcan muchas semanas: una línea por casilla.
  Widget _listaCasillas() => const Text(
        'El dibujo abarca demasiadas semanas para mostrarlo como rejilla.',
        style: TextStyle(fontSize: 10.5, color: _gris),
      );
}
