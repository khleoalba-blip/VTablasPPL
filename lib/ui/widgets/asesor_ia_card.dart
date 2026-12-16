import 'package:flutter/material.dart';

import '../../ai/asesor_ia_service.dart';
import '../../ai/nvidia_client.dart';
import '../../ai/nvidia_config.dart';
import '../../ai/openai_client.dart';
import '../../ai/openai_config.dart';
import '../../logic/asesor.dart';

/// Tarjeta opcional: la IA explica el resultado determinista, no lo reemplaza.
class AsesorIaCard extends StatefulWidget {
  const AsesorIaCard({
    super.key,
    required this.asesor,
    required this.estado,
    required this.turno,
  });

  final JugadaAsesorada asesor;
  final String estado;
  final String turno;

  @override
  State<AsesorIaCard> createState() => _AsesorIaCardState();
}

class _AsesorIaCardState extends State<AsesorIaCard> {
  final NvidiaConfig _config = NvidiaConfig();
  late final NvidiaClient _client = NvidiaClient(config: _config);
  final OpenAiConfig _openAiConfig = OpenAiConfig();
  late final OpenAiClient _openAiClient = OpenAiClient(config: _openAiConfig);

  bool _ocupado = false;
  String? _explicacion;

  @override
  void dispose() {
    _client.close();
    _openAiClient.close();
    super.dispose();
  }

  Future<void> _explicarConGPT() async {
    if (widget.asesor.vacio || _ocupado) return;
    setState(() { _ocupado = true; _explicacion = null; });
    try {
      if (!await _openAiConfig.tieneApiKey()) {
        throw const NvidiaApiException('Configura tu API Key en Herramientas > Inteligencia artificial > OpenAI · GPT.');
      }
      final model = await _openAiConfig.leerModelo();
      final answer = await AsesorIaService(_openAiClient).explicar(
        asesor: widget.asesor, estado: widget.estado, turno: widget.turno);
      if (!mounted) return;
      setState(() => _explicacion = answer);
    } catch (error) {
      if (mounted) setState(() => _explicacion = error.toString());
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _explicar() async {
    if (widget.asesor.vacio || _ocupado) return;
    setState(() {
      _ocupado = true;
      _explicacion = null;
    });
    try {
      if (!await _config.tieneApiKey()) {
        throw const NvidiaApiException(
          'Configura primero tu API Key en Herramientas > Inteligencia artificial · NVIDIA.',
        );
      }
      final respuesta = await AsesorIaService(_client).explicar(
        asesor: widget.asesor,
        estado: widget.estado,
        turno: widget.turno,
      );
      if (!mounted) return;
      setState(() => _explicacion = respuesta);
    } catch (error) {
      if (!mounted) return;
      setState(() => _explicacion = error.toString());
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFDCE7F2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(Icons.auto_awesome, color: Color(0xFF76B900), size: 19),
                SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Explicación con IA · NVIDIA',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'La IA interpreta el ranking y sus señales. No calcula ni modifica números, puntajes o probabilidades.',
              style: TextStyle(fontSize: 10.5, height: 1.4, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _ocupado || widget.asesor.vacio ? null : _explicar,
                icon: _ocupado
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.psychology_alt_outlined),
                label: Text(_ocupado ? 'Analizando…' : 'Explicar este resultado'),
              ),
            ),
            const SizedBox(height: 7),
            SizedBox(width: double.infinity, child: OutlinedButton.icon(
              onPressed: _ocupado || widget.asesor.vacio ? null : _explicarConGPT,
              icon: const Icon(Icons.psychology_alt_outlined, color: Color(0xFF10A37F)),
              label: const Text('Explicar este resultado con GPT'),
            )),
            if (_explicacion != null) ...<Widget>[
              const Divider(height: 18),
              SelectableText(
                _explicacion!,
                style: const TextStyle(fontSize: 12, height: 1.5),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
