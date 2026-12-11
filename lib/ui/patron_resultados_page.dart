import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../logic/patron_tabla.dart';
import '../state/app_state.dart';

const Color _acento = Color(0xFF0E63C4);
const Color _tinta = Color(0xFF0F172A);
const Color _gris = Color(0xFF64748B);
const Color _borde = Color(0xFFE2E8F0);
const Color _fondoSuave = Color(0xFFF8FAFC);

/// Ventana de resultados del patrón: arriba el dibujo, abajo sus apariciones
/// de la más nueva a la más vieja.
///
/// En cada aparición solo llevan color las casillas del patrón; el resto queda
/// en blanco para que la forma se lea de un vistazo.
class PatronResultadosPage extends StatefulWidget {
  const PatronResultadosPage({
    super.key,
    required this.state,
    required this.patron,
    this.indice,
  });

  final AppState state;
  final PatronTabla patron;

  /// Serie ya indexada, si quien abre la página la tiene.
  final Map<int, Map<String, String>>? indice;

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
      datos: widget.state.datos,
      patron: widget.patron,
      indice: widget.indice,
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

  // --- cabecera ------------------------------------------------------------

  Widget _cabecera(PatronTabla patron) {
    final desde = formatearOrden(patron.origen.first.orden);
    final hasta = formatearOrden(patron.origen.last.orden);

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
          VistaPatron(
            patron: patron,
            ancla: patron.origen.first.orden,
            colorDe: widget.state.colorDe,
          ),
          const SizedBox(height: 10),
          Text(
            'Dibujo original: $desde → $hasta · turnos ${patron.turnos.join(', ')}',
            style: const TextStyle(fontSize: 10.5, color: _gris),
          ),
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
                'en $_sorteos sorteos',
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
              'Probá con menos casillas o con otra lotería.',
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
    final siguiente = coincidencia.siguienteFijo;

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
            ],
          ),
          const SizedBox(height: 6),
          VistaPatron(
            patron: patron,
            ancla: coincidencia.ordenAncla,
            colorDe: widget.state.colorDe,
          ),
          if (siguiente != null && coincidencia.siguienteOrden != null) ...<Widget>[
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                const Icon(Icons.east, size: 11, color: _gris),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Después: $siguiente · ${coincidencia.siguienteTurno} '
                    '${formatearOrden(coincidencia.siguienteOrden!)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: _gris),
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

/// El dibujo dentro de su marco de semanas: una fila por semana y siete
/// columnas por turno.
///
/// Solo las casillas del patrón llevan color; el resto queda en blanco con un
/// borde tenue. Si el patrón abarca muchas semanas se muestra una lista de
/// casillas, porque una rejilla de veinte filas no se lee.
class VistaPatron extends StatelessWidget {
  const VistaPatron({
    super.key,
    required this.patron,
    required this.ancla,
    required this.colorDe,
  });

  final PatronTabla patron;

  /// Fecha de la casilla ancla del patrón.
  final int ancla;
  final Color? Function(String) colorDe;

  @override
  Widget build(BuildContext context) {
    final fechas = <String, (String, Color?)>{};
    for (final celda in patron.celdas) {
      final orden = ordenDeFecha(sumarDias(fechaDeOrden(ancla), celda.dias));
      fechas['$orden-${celda.turno}'] = (celda.fijo, colorDe(celda.fijo));
    }

    final inicio = sumarDias(fechaDeOrden(ancla), patron.diasMin);
    // Domingo de la semana del primer día del dibujo.
    final domingo = DateTime(
      inicio.year,
      inicio.month,
      inicio.day - (inicio.weekday % 7),
    );
    final ultimo = sumarDias(fechaDeOrden(ancla), patron.diasMax);
    final semanas = (diasEntre(domingo, ultimo) ~/ 7) + 1;

    if (semanas > 6) return _listaCasillas(fechas);

    final turnos = patron.turnos;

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
                      fechas['${ordenDeFecha(sumarDias(domingoFila, d))}-'
                          '${turnos[t]}'],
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
    (String, Color?)? dato,
    double lado,
    double alto,
    double fuente,
  ) {
    final esPatron = dato != null;
    final fondo = dato?.$2 ?? Colors.white;

    return Container(
      width: lado,
      height: alto,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: esPatron ? fondo : Colors.white,
        border: esPatron
            ? Border.all(color: _acento, width: 1.3)
            : Border.all(color: const Color(0xFFE8EDF3), width: 0.5),
      ),
      child: esPatron
          ? Text(
              dato.$1,
              style: TextStyle(
                fontSize: fuente,
                fontWeight: FontWeight.w700,
                color: fondo.computeLuminance() > 0.6
                    ? const Color(0xFF111111)
                    : Colors.white,
              ),
            )
          : null,
    );
  }

  /// Para dibujos que abarcan muchas semanas: una línea por casilla.
  Widget _listaCasillas(Map<String, (String, Color?)> fechas) {
    final celdas = patron.celdas.toList()
      ..sort((a, b) {
        final porDia = a.dias.compareTo(b.dias);
        return porDia != 0
            ? porDia
            : ordenDeTurno(patron.estado, a.turno)
                .compareTo(ordenDeTurno(patron.estado, b.turno));
      });

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (final celda in celdas)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration: BoxDecoration(
              color: fechas['${ordenDeFecha(sumarDias(fechaDeOrden(ancla), celda.dias))}-${celda.turno}']
                      ?.$2 ??
                  Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _acento, width: 1.2),
            ),
            child: Text(
              '${celda.fijo} · ${celda.turno} +${celda.dias}d',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Color(0xFF111111),
              ),
            ),
          ),
      ],
    );
  }
}
