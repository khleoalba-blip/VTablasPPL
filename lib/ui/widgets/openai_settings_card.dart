import 'package:flutter/material.dart';

import '../../ai/nvidia_client.dart';
import '../../ai/openai_client.dart';
import '../../ai/openai_config.dart';

/// Ajustes BYOK de OpenAI independientes de la cuenta NVIDIA.
class OpenAiSettingsCard extends StatefulWidget {
  const OpenAiSettingsCard({super.key});

  @override
  State<OpenAiSettingsCard> createState() => _OpenAiSettingsCardState();
}

class _OpenAiSettingsCardState extends State<OpenAiSettingsCard> {
  final OpenAiConfig _config = OpenAiConfig();
  late final OpenAiClient _client = OpenAiClient(config: _config);
  final TextEditingController _key = TextEditingController();
  String _model = OpenAiConfig.modeloEconomico;
  bool _saved = false, _loading = true, _busy = false, _show = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final key = await _config.leerApiKey();
    final model = await _config.leerModelo();
    if (!mounted) return;
    setState(() {
      _saved = key != null && key.isNotEmpty;
      _model = OpenAiConfig.modelos.containsKey(model)
          ? model : OpenAiConfig.modeloEconomico;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _key.dispose();
    _client.close();
    super.dispose();
  }

  Future<void> _save() async {
    if (_key.text.trim().isEmpty) {
      setState(() => _status = 'Escribe tu API Key antes de guardarla.');
      return;
    }
    setState(() { _busy = true; _status = null; });
    try {
      await _config.guardarApiKey(_key.text);
      await _config.guardarModelo(_model);
      _key.clear();
      if (mounted) setState(() { _saved = true; _status = 'Clave OpenAI guardada de forma segura.'; });
    } catch (e) {
      if (mounted) setState(() => _status = 'No se pudo guardar: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _test() async {
    setState(() { _busy = true; _status = null; });
    try {
      if (_key.text.trim().isNotEmpty) {
        await _config.guardarApiKey(_key.text);
        _key.clear();
        _saved = true;
      }
      await _config.guardarModelo(_model);
      final result = await _client.probarConexion(model: _model);
      if (mounted) setState(() => _status = result);
    } catch (e) {
      if (mounted) setState(() => _status = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    await _config.eliminarApiKey();
    if (mounted) setState(() { _saved = false; _key.clear(); _status = 'Clave OpenAI eliminada de este dispositivo.'; });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Card(child: Padding(
      padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())));
    return Card(child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.psychology_alt, color: Color(0xFF10A37F)),
          SizedBox(width: 9),
          Text('OpenAI · GPT', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 8),
        const Text('Conecta tu propia cuenta de OpenAI. La clave se guarda cifrada en este dispositivo y no se incluye en el APK.',
          style: TextStyle(fontSize: 12, height: 1.4)),
        const SizedBox(height: 12),
        TextField(controller: _key, obscureText: !_show, autocorrect: false,
          enableSuggestions: false, decoration: InputDecoration(
            labelText: _saved ? 'API Key guardada · introduce otra para reemplazarla' : 'API Key de OpenAI',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(onPressed: () => setState(() => _show = !_show),
              icon: Icon(_show ? Icons.visibility_off : Icons.visibility)),
          )),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          isExpanded: true, value: _model,
          decoration: const InputDecoration(labelText: 'Modelo GPT', border: OutlineInputBorder()),
          items: OpenAiConfig.modelos.entries.map((e) => DropdownMenuItem(
            value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))).toList(),
          onChanged: _busy ? null : (v) { if (v != null) setState(() => _model = v); },
        ),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: _busy ? null : _save, icon: const Icon(Icons.lock_outline),
          label: const Text('Guardar API Key OpenAI'))),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: OutlinedButton.icon(
          onPressed: _busy ? null : _test,
          icon: _busy ? const SizedBox(width: 16, height: 16,
            child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.wifi_tethering),
          label: const Text('Probar conexión con GPT'))),
        if (_saved) TextButton.icon(onPressed: _busy ? null : _delete,
          icon: const Icon(Icons.delete_outline), label: const Text('Eliminar API Key OpenAI')),
        if (_status != null) Padding(padding: const EdgeInsets.only(top: 8),
          child: Text(_status!, style: const TextStyle(fontSize: 12))),
      ]),
    ));
  }
}
