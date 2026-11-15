import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../state/app_state.dart';

class DatosPage extends StatefulWidget {
  const DatosPage({super.key, required this.state});

  final AppState state;

  @override
  State<DatosPage> createState() => _DatosPageState();
}

class _DatosPageState extends State<DatosPage> {
  final ScrollController _scroll = ScrollController();
  final List<String> _log = <String>[];
  double _progreso = 0;
  bool _corriendo = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _actualizar() async {
    if (_corriendo) return;
    setState(() {
      _corriendo = true;
      _progreso = 0;
      _log
        ..clear()
        ..add('Iniciando actualización…');
    });
    _desplazar();

    try {
      final resultado = await widget.state.actualizar((progreso, mensaje) {
        if (!mounted) return;
        setState(() {
          _progreso = progreso;
          _log.add(mensaje);
        });
        _desplazar();
      });
      if (!mounted) return;
      setState(() {
        _progreso = 1;
        _log.add(
          'Listo · ${resultado.datos.length} registros · '
          '${resultado.nuevos} nuevos · ${resultado.reemplazos} reemplazos',
        );
        if (resultado.alternativos > 0) {
          _log.add(
            '${resultado.alternativos} sorteo(s) completados por la fuente '
            'alternativa: ${resultado.completados.join(', ')}',
          );
        }
        if (resultado.fallos.isNotEmpty) {
          _log.add(
            'Algunas secciones no se actualizaron: '
            '${resultado.fallos.length}. Se reintentará en la próxima.',
          );
        }
        if (resultado.sinDatos.isNotEmpty) {
          _log.add(
            'Secciones sin resultados nuevos: ${resultado.sinDatos.length}.',
          );
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _progreso = 0;
        _log.add('No se pudo completar la actualización. '
            'Revisa la conexión e inténtalo de nuevo.');
      });
    } finally {
      if (mounted) setState(() => _corriendo = false);
      _desplazar();
    }
  }

  void _desplazar() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final porAnio = state.conteoPorAnio;
    final porEstado = state.conteoPorEstado;
    final anios = porAnio.keys.toList()..sort();

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      children: <Widget>[
        Card(
          shape: _forma(),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Actualizar resultados',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Descarga los resultados nuevos de las tres loterías y los '
                  'mezcla con la base local. No borra nada: un sorteo solo se '
                  'reemplaza si llegó corregido. Suele tardar uno o dos minutos.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(Icons.info_outline, size: 15, color: Color(0xFF2563EB)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Necesita conexión a internet. Si algo falla, la base '
                          'anterior se conserva intacta.',
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.4,
                            color: Color(0xFF1E40AF),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _corriendo ? null : _actualizar,
                    icon: _corriendo
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_download, size: 18),
                    label: Text(
                      _corriendo ? 'Actualizando…' : 'Actualizar base',
                    ),
                  ),
                ),
                if (_corriendo || _progreso > 0) ...<Widget>[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: _progreso == 0 ? null : _progreso,
                      minHeight: 8,
                    ),
                  ),
                ],
                if (_log.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    height: 180,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListView.builder(
                      controller: _scroll,
                      itemCount: _log.length,
                      itemBuilder: (context, indice) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            _log[indice],
                            style: const TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 11.5,
                              fontFamily: 'monospace',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          shape: _forma(),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Base local',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    _metrica('${state.totalRegistros}', 'sorteos'),
                    const SizedBox(width: 10),
                    _metrica(state.ultimaFecha ?? '—', 'último registro'),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final anio in anios)
                      Chip(
                        label: Text('$anio · ${porAnio[anio]}'),
                        visualDensity: VisualDensity.compact,
                      ),                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final estado in kEstados)
                      Chip(
                        label: Text(
                          '${nombreEstado(estado)} · ${porEstado[estado] ?? 0}',
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          shape: _forma(),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/icon/icono_app.png',
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'VTablasPPL',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'Migración Flutter de la app de escritorio',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Las tablas se generan con los "fijos" (2.º y 3.er dígito del '
                  'sorteo y su inverso), igual que en la versión original. Los '
                  'colores salen de tus reglas; el predictor usa resonancia '
                  'cromática, radar temporal y transición Midday → Evening.',
                  style: TextStyle(fontSize: 12.5, height: 1.35),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  RoundedRectangleBorder _forma() => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      );

  Widget _metrica(String valor, String etiqueta) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              valor,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            Text(
              etiqueta,
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }
}
