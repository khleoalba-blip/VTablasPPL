import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/constants.dart';
import '../models/prediccion_guardada.dart';
import '../models/sorteo.dart';
import '../state/app_state.dart';

class HistorialPage extends StatefulWidget {
  const HistorialPage({super.key, required this.state});

  final AppState state;

  @override
  State<HistorialPage> createState() => _HistorialPageState();
}

class _HistorialPageState extends State<HistorialPage> {
  Map<String, List<String>> _charada = <String, List<String>>{};
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarCharada();
  }

  Future<void> _cargarCharada() async {
    try {
      final crudo = await rootBundle.loadString('assets/data/charada.json');
      final datos = jsonDecode(crudo) as Map<String, dynamic>;
      final mapa = <String, List<String>>{};
      datos.forEach((clave, valor) {
        if (valor is List) {
          mapa[clave] = valor.whereType<String>().toList();
        }
      });
      if (!mounted) return;
      setState(() {
        _charada = mapa;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final historial = widget.state.historial;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      children: <Widget>[
        _extras(),
        const SizedBox(height: 10),
        if (historial.isEmpty)
          _aviso('Todavía no has guardado predicciones.\n'
              'Genera una en la pestaña Predicción y pulsa "Guardar".')
        else ...<Widget>[
          Row(
            children: <Widget>[
              Text(
                'Historial (${historial.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _confirmarBorrado,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Borrar'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
          for (final prediccion in historial) ...<Widget>[
            _entrada(prediccion),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  // --- historial -----------------------------------------------------------

  Sorteo? _siguienteSorteo(PrediccionGuardada prediccion) {
    for (final sorteo in widget.state.datos) {
      if (sorteo.state == prediccion.estado &&
          sorteo.draw == prediccion.turno &&
          sorteo.orden > prediccion.ordenUltimo) {
        return sorteo;
      }
    }
    return null;
  }

  Widget _entrada(PrediccionGuardada prediccion) {
    final siguiente = _siguienteSorteo(prediccion);
    final fijoReal = siguiente == null || siguiente.fijos.isEmpty
        ? null
        : int.tryParse(siguiente.fijos.first);
    final acierto = fijoReal == null ? null : prediccion.top.contains(fijoReal);

    final Color color;
    final String etiqueta;
    if (acierto == null) {
      color = const Color(0xFF64748B);
      etiqueta = 'PENDIENTE';
    } else if (acierto) {
      color = const Color(0xFF16A34A);
      etiqueta = 'ACIERTO';
    } else {
      color = const Color(0xFFDC2626);
      etiqueta = 'FALLO';
    }

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  '${nombreEstado(prediccion.estado)} · '
                  '${nombreTurno(prediccion.turno)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _formatearFecha(prediccion.fecha),
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: color.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    etiqueta,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                for (final fijo in prediccion.top.take(5))
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Container(
                      width: 36,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        fijo.toString().padLeft(2, '0'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                const Spacer(),
                if (fijoReal != null)
                  Text(
                    'salió ${fijoReal.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Último sorteo analizado: ${prediccion.ultimaFecha} · '
              'top ${prediccion.top.length} · peso ${prediccion.total}'
              '${prediccion.decena == null ? '' : ' · decena ${prediccion.decena} e terminal ${prediccion.terminal}'}',
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatearFecha(String iso) {
    final fecha = DateTime.tryParse(iso);
    if (fecha == null) return iso;
    return '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')} '
        '${fecha.hour.toString().padLeft(2, '0')}:'
        '${fecha.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _confirmarBorrado() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Borrar historial'),
        content: const Text('Se eliminarán todas las predicciones guardadas.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );

    if (confirmado == true) {
      await widget.state.borrarHistorial();
    }
  }

  // --- extras --------------------------------------------------------------

  Widget _extras() {
    final hoy = DateTime.now();
    final diaDelAnio = hoy.difference(DateTime(hoy.year)).inDays;
    final clave = ((diaDelAnio * 7 + hoy.year) % 100).toString().padLeft(2, '0');
    final palabras = _charada[clave] ?? const <String>[];
    final suerte = (diaDelAnio * 13 + hoy.month * 7) % 100;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(Icons.auto_awesome, size: 18, color: Color(0xFFF59E0B)),
                SizedBox(width: 8),
                Text(
                  'Extras del día',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_cargando)
              const Text(
                'Cargando charadas…',
                style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
              )
            else ...<Widget>[
              Row(
                children: <Widget>[
                  _ficha('Charada', clave),
                  const SizedBox(width: 10),
                  _ficha('Suerte', suerte.toString().padLeft(2, '0')),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      palabras.isEmpty
                          ? 'Sin palabras para hoy'
                          : palabras.take(3).join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Color del día: ${_colorDelDia(suerte)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _ficha(String etiqueta, String valor) {
    return Container(
      width: 64,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: <Widget>[
          Text(
            valor,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            etiqueta,
            style: const TextStyle(fontSize: 9, color: Color(0xFFCBD5E1)),
          ),
        ],
      ),
    );
  }

  String _colorDelDia(int numero) {
    const colores = <String>[
      'Amarillo',
      'Morado',
      'Verde',
      'Rojo',
      'Azul',
    ];
    final decena = numero ~/ 10;
    final terminal = numero % 10;
    return '${colores[decena % 5]} y ${colores[terminal % 5]}';
  }

  Widget _aviso(String texto) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF64748B)),
        ),
      ),
    );
  }
}
