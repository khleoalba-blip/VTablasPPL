import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/material.dart';

import '../../ai/asesor_ia_service.dart';
import '../../ai/nvidia_client.dart';
import '../../ai/nvidia_config.dart';
import '../../data/charadas.dart';
import '../../logic/backtest_asesor.dart';
import '../../state/app_state.dart';

/// Backtest walk-forward del asesor completo. Se ejecuta fuera del hilo visual.
class BacktestAsesorCard extends StatefulWidget {
  const BacktestAsesorCard({super.key, required this.state});

  final AppState state;

  @override
  State<BacktestAsesorCard> createState() => _BacktestAsesorCardState();
}

class _BacktestAsesorCardState extends State<BacktestAsesorCard> {
  static const _catalogo = <SerieAsesorBacktest>[
    SerieAsesorBacktest(estado: 'FL', turno: 'M'),
    SerieAsesorBacktest(estado: 'FL', turno: 'E'),
    SerieAsesorBacktest(estado: 'GA', turno: 'M'),
    SerieAsesorBacktest(estado: 'GA', turno: 'E'),
    SerieAsesorBacktest(estado: 'GA', turno: 'N'),
    SerieAsesorBacktest(estado: 'NY', turno: 'M'),
    SerieAsesorBacktest(estado: 'NY', turno: 'E'),
  ];

  final Set<String> _seriesSeleccionadas = <String>{};
  int _cantidadCortes = 20;
  bool _ocupado = false;
  bool _interpretando = false;
  String? _error;
  String? _explicacion;
  final NvidiaConfig _config = NvidiaConfig();
  late final NvidiaClient _client = NvidiaClient(config: _config);
  ResultadoAsesorWalkForward? _resultado;

  static String _claveSerie(SerieAsesorBacktest serie) =>
      '${serie.estado}_${serie.turno}';

  int _cantidadDe(SerieAsesorBacktest serie) => widget.state.datos
      .where((s) => s.state == serie.estado && s.draw == serie.turno)
      .length;

  List<SerieAsesorBacktest> get _seriesElegibles => _catalogo
      .where((serie) => _cantidadDe(serie) > 300)
      .toList(growable: false);

  List<SerieAsesorBacktest> get _seriesActivas => _seriesElegibles
      .where((serie) => _seriesSeleccionadas.contains(_claveSerie(serie)))
      .toList(growable: false);

  int get _disponibles =>
      _seriesActivas.fold(0, (total, serie) => total + _cantidadDe(serie));

  @override
  void initState() {
    super.initState();
    _seriesSeleccionadas.addAll(
      _seriesElegibles.map(_claveSerie),
    );
  }

  void _alternarSerie(SerieAsesorBacktest serie, bool seleccionada) {
    setState(() {
      final clave = _claveSerie(serie);
      if (seleccionada) {
        _seriesSeleccionadas.add(clave);
      } else {
        _seriesSeleccionadas.remove(clave);
      }
      _resultado = null;
      _explicacion = null;
      _error = null;
    });
  }

  Future<void> _ejecutar() async {
    if (_ocupado || _seriesActivas.isEmpty) return;
    setState(() {
      _ocupado = true;
      _error = null;
      _resultado = null;
    });

    try {
      // Crear una instantánea serializable antes de entrar al isolate.
      // No capturar AppState, State, BuildContext ni callbacks de Flutter.
      final datosJson = jsonEncode(
        widget.state.datos.map((sorteo) => sorteo.toJson()).toList(),
      );
      final secuencia1 = widget.state.secuencia1;
      final colores = <String, int>{};
      for (var fijo = 0; fijo < 100; fijo++) {
        final etiqueta = fijo.toString().padLeft(2, '0');
        final color = widget.state.colorDe(etiqueta);
        if (color != null) colores[etiqueta] = color.toARGB32();
      }

      await Charadas.cargar();
      final charadaJson = jsonEncode(Charadas.porNumero);
      final seriesJson = jsonEncode(
        _seriesActivas
            .map((serie) => <String, Object>{
                  'estado': serie.estado,
                  'turno': serie.turno,
                  'cortes': _cantidadCortes,
                })
            .toList(growable: false),
      );
      final coloresJson = jsonEncode(colores);

      final resultado = await Isolate.run<ResultadoAsesorWalkForward>(
        () => medirAsesorWalkForwardDesdeJson(
          datosJson: datosJson,
          seriesJson: seriesJson,
          coloresJson: coloresJson,
          charadaJson: charadaJson,
          secuencia1: secuencia1,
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
        estado: _seriesActivas.map((s) => s.estado).toSet().join('/'),
        turno: _seriesActivas.map((s) => s.turno).toSet().join('/'),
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
    final resultado = _resultado;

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
            const Text(
              'Series para comparar',
              style: TextStyle(fontSize: 11, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: <Widget>[
                for (final serie in _catalogo)
                  FilterChip(
                    label: Text('${serie.estado} ${serie.turno}'),
                    selected: _seriesSeleccionadas.contains(_claveSerie(serie)),
                    onSelected: _ocupado || _interpretando || _cantidadDe(serie) <= 300
                        ? null
                        : (valor) => _alternarSerie(serie, valor),
                    avatar: _cantidadDe(serie) <= 300
                        ? const Icon(Icons.lock_outline, size: 14)
                        : null,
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
                  onChanged: _ocupado || _interpretando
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
              '${_seriesActivas.length} series seleccionadas · $cantidad sorteos '
              'disponibles en conjunto (más de 300 por serie).',
              style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: _ocupado || _seriesActivas.isEmpty ? null : _ejecutar,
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
            if (resultado != null && resultado.cortes > 0) ...<Widget>[
              const Divider(height: 20),
              Text(
                'Resultado conjunto · ${resultado.series.length} series',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                '${resultado.cortes} cortes evaluados · ${resultado.omitidos} omitidos',
                style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 8),
              for (final medida in resultado.metricas) _filaMedida(medida),
              const SizedBox(height: 12),
              const Text(
                'Desglose por lotería y turno',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              for (final serie in resultado.series) ...<Widget>[
                Text(
                  '${serie.estado} ${serie.turno} · ${serie.desde} a ${serie.hasta}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  '${serie.cortes} cortes evaluados · ${serie.omitidos} omitidos',
                  style: const TextStyle(fontSize: 9.5, color: Color(0xFF64748B)),
                ),
                for (final medida in serie.metricas) _filaMedida(medida),
                const Divider(height: 12),
              ],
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
