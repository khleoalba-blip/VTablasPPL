import 'package:flutter/material.dart';

import '../logic/predictor.dart';
import '../state/app_state.dart';

class PredictorPage extends StatefulWidget {
  const PredictorPage({super.key, required this.state});

  final AppState state;

  @override
  State<PredictorPage> createState() => _PredictorPageState();
}

class _PredictorPageState extends State<PredictorPage> {
  Prediccion? _prediccion;
  int _firma = -1;

  int get _firmaActual => Object.hash(
        widget.state.datos.length,
        widget.state.reglas.length,
        widget.state.ultimaFecha,
      );

  Prediccion? get _actual {
    if (_firma != _firmaActual) {
      _firma = _firmaActual;
      _prediccion = Predictor(
        datos: widget.state.datos,
        reglas: widget.state.reglas,
      ).calcular();
    }
    return _prediccion;
  }

  @override
  Widget build(BuildContext context) {
    final prediccion = _actual;

    if (prediccion == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No hay datos suficientes de Florida para calcular el predictor.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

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
                Row(
                  children: <Widget>[
                    const Icon(Icons.psychology, color: Color(0xFF6D28D9)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Análisis inteligente · FL',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4C1D95),
                        ),
                      ),
                    ),
                    Text(
                      '${prediccion.totalSorteos} sorteos',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Últimos registrados: M(${prediccion.fMidday}) · '
                  'E(${prediccion.fEvening})  [${prediccion.diaSemana}]',
                  style: const TextStyle(fontWeight: FontWeight.w600),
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
                const Text(
                  'Reglas aplicadas',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _vineta(
                  'Resonancia cromática: los ${prediccion.diaSemana} '
                  'dominan el color ${prediccion.colorDominante} '
                  '(${prediccion.terminalesColor.isEmpty ? 'sin terminales' : 'terminales ${prediccion.terminalesColor.join(', ')}'}).',
                ),
                _vineta(
                  'Radar temporal (+8, +7, +9): apuntando a decenas '
                  '${prediccion.decenasRadar.isEmpty ? 'variadas' : prediccion.decenasRadar.join(', ')}.',
                ),
                _vineta(
                  'Transición M→E del mismo día: reacciona hacia terminales '
                  '${prediccion.terminalesTransicion.isEmpty ? 'variadas' : prediccion.terminalesTransicion.join(', ')}.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        _objetivo(
          titulo: 'Objetivo 1 · FL Midday',
          colorFondo: const Color(0xFFEFF6FF),
          colorBorde: const Color(0xFFBFDBFE),
          colorTitulo: const Color(0xFF1E3A8A),
          filas: <Widget>[
            _etiqueta('Micro-serie (inv. 5 → ganancia neta 75)'),
            _jugadas(prediccion.microMidday, const Color(0xFFB91C1C)),
            const SizedBox(height: 8),
            _etiqueta('Serie completa por color (inv. 10 → ganancia neta 70)'),
            Text(
              prediccion.serieColorMidday,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFFB91C1C),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _objetivo(
          titulo: 'Objetivo 2 · FL Evening',
          colorFondo: const Color(0xFFECFDF5),
          colorBorde: const Color(0xFFA7F3D0),
          colorTitulo: const Color(0xFF065F46),
          filas: <Widget>[
            _etiqueta('Micro-serie reacción (inv. 4 → ganancia neta 76)'),
            _jugadas(prediccion.microEvening, const Color(0xFF6D28D9)),
            const SizedBox(height: 8),
            _etiqueta('Par cromático congelante (inv. 1 → ganancia neta 79)'),
            Text(
              prediccion.parCromatico,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6D28D9),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'Solo necesitas acertar 1 de cada 4 jugadas para ser rentable.',
            style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => setState(() => _firma = -1),
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Recalcular'),
        ),
      ],
    );
  }

  RoundedRectangleBorder _forma() => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      );

  Widget _vineta(String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
            Expanded(
              child: Text(texto, style: const TextStyle(fontSize: 13)),
            ),
          ],
        ),
      );

  Widget _etiqueta(String texto) => Text(
        texto,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      );

  Widget _jugadas(List<String> jugadas, Color color) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final jugada in jugadas)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              jugada,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
      ],
    );
  }

  Widget _objetivo({
    required String titulo,
    required Color colorFondo,
    required Color colorBorde,
    required Color colorTitulo,
    required List<Widget> filas,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorFondo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorBorde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            titulo,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: colorTitulo,
            ),
          ),
          const SizedBox(height: 8),
          ...filas,
        ],
      ),
    );
  }
}
