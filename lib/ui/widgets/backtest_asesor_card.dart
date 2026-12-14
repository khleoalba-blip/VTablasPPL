import 'dart:isolate';
import 'dart:ui' show Color;

import 'package:flutter/material.dart';

import '../../ai/asesor_ia_service.dart';
import '../../ai/nvidia_client.dart';
import '../../ai/nvidia_config.dart';
import '../../data/charadas.dart';
import '../../logic/backtest_asesor.dart';
import '../../models/sorteo.dart';
import '../../state/app_state.dart';

/// Backtest walk-forward del asesor completo. Se ejecuta fuera del hilo visual.
class BacktestAsesorCard extends StatefulWidget {
  const BacktestAsesorCard({super.key, required this.state});

  final AppState state;

  @override
  State<BacktestAsesorCard> createState() => _BacktestAsesorCardState();
}

class _BacktestAsesorCardState extends State<BacktestAsesorCard> {
  static const _estados = <String>['FL', 'GA', 'NY'];
  static const _turnos = <String, List<String>>{
    'FL': <String>['M', 'E'],
    'GA': <String>['M', 'E', 'N'],
    'NY': <String>['M', 'E'],
  };

  String _estado = 'FL';
  String _turno = 'M';
  int _cantidadCortes = 20;
  bool _ocupado = false;
  bool _interpretando = false;
  String? _error;
  String? _explicacion;
  final NvidiaConfig _config = NvidiaConfig();
  late final NvidiaClient _client = NvidiaClient(config: _config);
  ResultadoAsesorWalkForward? _resultado;

  int get _disponibles => widget.state.datos
      .where((s) => s.state == _estado && s.draw == _turno)
      .length;

  Future<void> _ejecutar() async {
    if (_ocupado || _disponibles <= 300) return;
    setState(() {
      _ocupado = true;
      _error = null;
      _resultado = null;
    });

    try {
      final datos = List<Sorteo>.of(widget.state.datos);
      final secuencia1 = widget.state.secuencia1;
      final colores = <String, int>{};
      for (var fijo = 0; fijo < 100; fijo++) {
        final etiqueta = fijo.toString().padLeft(2, '0');
        final color = widget.state.colorDe(etiqueta);
        if (color != null) colores[etiqueta] = color.toARGB32();
      }

      await Charadas.cargar();
      final cache = Charadas.cache;
      final charada = cache == null
          ? null
          : <String, List<({int fijo, String palabra})>>{
              for (final entrada in cache.entries)
                entrada.key: <({int fijo, String palabra})>[
                  for (final item in entrada.value)
                    if (int.tryParse(item.numero) case final fijo?)
                      (fijo: fijo, palabra: item.palabra),
                ],
            };

      final estado = _estado;
      final turno = _turno;
      final cortes = _cantidadCortes;
      final resultado = await Isolate.run<ResultadoAsesorWalkForward>(
        () => medirAsesorWalkForward(
          datos: datos,
          series: <SerieAsesorBacktest>[
            SerieAsesorBacktest(
              estado: estado,
              turno: turno,
              cortes: cortes,
            ),
          ],
          secuencia1: secuencia1,
          colorDe: (fijo) {
            final valor = colores[fijo];
            return valor == null ? null : Color(valor);
          },
          charada: charada,
        ),
      );

      if (!mounted) return;
      setState(() => _resultado = resultado);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo completar la evaluación: $error');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  Future<void> _interpretar() async {
    final resultado = _resultado;
    if (_interpretando || resultado == null || resultado.cortes == 0) return;
    setState(() {
      _interpretando = true;
      _explicacion = null;
    });
    try {
      if (!await _config.tieneApiKey()) {
        throw const NvidiaApiException(
          'Configura primero tu API Key en Herramientas > Inteligencia artificial · NVIDIA.',
        );
      }
      final respuesta = await AsesorIaService(_client).explicarBacktest(
        backtest: resultado,
        estado: _estado,
        turno: _turno,
      );
      if (!mounted) return;
      setState(() => _explicacion = respuesta);
    } catch (error) {
      if (!mounted) return;
      setState(() => _explicacion = error.toString());
    } finally {
      if (mounted) setState(() => _interpretando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cantidad = _disponibles;
    final serie = _resultado?.series.isNotEmpty == true
        ? _resultado!.series.first
        : null;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Evaluación histórica del asesor',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Walk-forward: cada predicción utiliza únicamente sorteos '
              'anteriores al día evaluado. Se excluye el día completo.',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.4,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _estado,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Lotería',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: <DropdownMenuItem<String>>[
                      for (final estado in _estados)
                        DropdownMenuItem(value: estado, child: Text(estado)),
                    ],
                    onChanged: _ocupado
                        ? null
                        : (valor) {
                            if (valor == null) return;
                            setState(() {
                              _estado = valor;
                              if (!_turnos[valor]!.contains(_turno)) {
                                _turno = _turnos[valor]!.first;
                              }
                              _resultado = null;
                            });
                          },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _turno,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Turno',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: <DropdownMenuItem<String>>[
                      for (final turno in _turnos[_estado]!)
                        DropdownMenuItem(value: turno, child: Text(turno)),
                    ],
                    onChanged: _ocupado
                        ? null
                        : (valor) {
                            if (valor == null) return;
                            setState(() {
                              _turno = valor;
                              _resultado = null;
                            });
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Cortes recientes a evaluar',
                    style: TextStyle(fontSize: 11, color: Color(0xFF475569)),
                  ),
                ),
                DropdownButton<int>(
                  value: _cantidadCortes,
                  isDense: true,
                  items: const <DropdownMenuItem<int>>[
                    DropdownMenuItem(value: 20, child: Text('20')),
                    DropdownMenuItem(value: 40, child: Text('40')),
                    DropdownMenuItem(value: 80, child: Text('80')),
                  ],
                  onChanged: _ocupado
                      ? null
                      : (valor) {
                          if (valor != null) {
                            setState(() {
                              _cantidadCortes = valor;
                              _resultado = null;
                            });
                          }
                        },
                ),
              ],
            ),
            Text(
              '${cantidad} sorteos disponibles · se requieren más de 300 '
              'para iniciar el entrenamiento.',
              style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: _ocupado || cantidad <= 300 ? null : _ejecutar,
                icon: _ocupado
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.query_stats),
                label: Text(_ocupado
                    ? 'Evaluando historial…'
                    : 'Ejecutar backtest'),
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(fontSize: 11, color: Color(0xFFB91C1C)),
              ),
            ],
            if (serie != null) ...<Widget>[
              const Divider(height: 20),
              Text(
                '${serie.estado} ${serie.turno} · ${serie.desde} a ${serie.hasta}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                '${serie.cortes} cortes evaluados · ${serie.omitidos} omitidos',
                style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 8),
              for (final medida in serie.metricas) _filaMedida(medida),
              const SizedBox(height: 8),
              const Text(
                'IC95 % de Wilson descriptivo. Los cortes temporales pueden '
                'estar relacionados: este intervalo no constituye una prueba '
                'confirmatoria ni una garantía futura.',
                style: TextStyle(
                  fontSize: 9.5,
                  height: 1.35,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _interpretando ? null : _interpretar,
                  icon: _interpretando
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(_interpretando
                      ? 'Interpretando evaluación…'
                      : 'Interpretar resultados con IA · NVIDIA'),
                ),
              ),
              if (_explicacion != null) ...<Widget>[
                const Divider(height: 18),
                SelectableText(
                  _explicacion!,
                  style: const TextStyle(fontSize: 11.5, height: 1.45),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _filaMedida(MedidaTopAsesor medida) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              SizedBox(
                width: 48,
                child: Text(
                  'Top ${medida.k}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '${medida.aciertos}/${medida.cortes} · '
                  '${medida.tasa.toStringAsFixed(2)} %',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              Text(
                'azar ${medida.azar.toStringAsFixed(0)} %',
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'IC95 % ${medida.limiteInferior95.toStringAsFixed(2)}–'
              '${medida.limiteSuperior95.toStringAsFixed(2)} · '
              'z descriptivo ${medida.zVsAzar.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 9.5,
                color: Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
