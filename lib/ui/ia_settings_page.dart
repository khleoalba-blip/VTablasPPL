import 'package:flutter/material.dart';

import '../ai/nvidia_client.dart';
import '../ai/nvidia_config.dart';
import 'widgets/openai_settings_card.dart';

class IaSettingsPage extends StatefulWidget {
  const IaSettingsPage({super.key});

  @override
  State<IaSettingsPage> createState() => _IaSettingsPageState();
}

class _IaSettingsPageState extends State<IaSettingsPage> {
  final NvidiaConfig _config = NvidiaConfig();
  late final NvidiaClient _client = NvidiaClient(config: _config);
  final TextEditingController _apiKey = TextEditingController();

  String _modelo = NvidiaConfig.modeloRapido;
  bool _cargando = true;
  bool _guardada = false;
  bool _mostrar = false;
  bool _ocupado = false;
  String? _estado;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final key = await _config.leerApiKey();
    final model = await _config.leerModelo();
    if (!mounted) return;
    setState(() {
      _guardada = key != null && key.isNotEmpty;
      _modelo = NvidiaConfig.modelos.containsKey(model)
          ? model
          : NvidiaConfig.modeloRapido;
      _cargando = false;
    });
  }

  @override
  void dispose() {
    _apiKey.dispose();
    _client.close();
    super.dispose();
  }

  Future<void> _guardar() async {
    final key = _apiKey.text.trim();
    if (key.isEmpty) {
      setState(() => _estado = 'Escribe tu API Key antes de guardarla.');
      return;
    }
    setState(() { _ocupado = true; _estado = null; });
    try {
      await _config.guardarApiKey(key);
      await _config.guardarModelo(_modelo);
      if (!mounted) return;
      _apiKey.clear();
      setState(() {
        _guardada = true;
        _estado = 'API Key guardada de forma segura en este dispositivo.';
      });
    } catch (error) {
      if (mounted) setState(() => _estado = 'No se pudo guardar la clave: $error');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _probar() async {
    setState(() { _ocupado = true; _estado = null; });
    try {
      if (_apiKey.text.trim().isNotEmpty) {
        await _config.guardarApiKey(_apiKey.text.trim());
        _apiKey.clear();
        _guardada = true;
      }
      await _config.guardarModelo(_modelo);
      final respuesta = await _client.probarConexion(model: _modelo);
      if (!mounted) return;
      setState(() => _estado = respuesta);
    } catch (error) {
      if (mounted) setState(() => _estado = error.toString());
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _eliminar() async {
    await _config.eliminarApiKey();
    if (!mounted) return;
    setState(() {
      _guardada = false;
      _apiKey.clear();
      _estado = 'API Key eliminada de este dispositivo.';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    Icon(Icons.auto_awesome, color: Color(0xFF76B900)),
                    SizedBox(width: 9),
                    Text('NVIDIA NIM', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Conecta tu propia cuenta NVIDIA. Tu clave se guarda cifrada en el almacenamiento seguro de Android y no se incluye en el APK.',
                  style: TextStyle(fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _apiKey,
                  obscureText: !_mostrar,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: _guardada ? 'API Key guardada · introduce otra para reemplazarla' : 'API Key de NVIDIA',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: _mostrar ? 'Ocultar clave' : 'Mostrar clave',
                      onPressed: () => setState(() => _mostrar = !_mostrar),
                      icon: Icon(_mostrar ? Icons.visibility_off : Icons.visibility),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _modelo,
                  decoration: const InputDecoration(
                    labelText: 'Modelo de IA',
                    border: OutlineInputBorder(),
                  ),
                  items: NvidiaConfig.modelos.entries.map((entry) =>
                    DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(entry.value, overflow: TextOverflow.ellipsis),
                    ),
                  ).toList(),
                  onChanged: _ocupado ? null : (value) {
                    if (value != null) setState(() => _modelo = value);
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _ocupado ? null : _guardar,
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Guardar API Key'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _ocupado ? null : _probar,
                    icon: _ocupado
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.wifi_tethering),
                    label: const Text('Probar conexión con NVIDIA'),
                  ),
                ),
                if (_guardada) ...<Widget>[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _ocupado ? null : _eliminar,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Eliminar API Key'),
                  ),
                ],
                if (_estado != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_estado!, style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        const OpenAiSettingsCard(),
        const SizedBox(height: 8),
        const Text(
          'La IA explica los resultados calculados por VTablasPPL. No genera ni modifica rankings, probabilidades o estadísticas. Los límites y el consumo pertenecen a tu cuenta NVIDIA.',
          style: TextStyle(fontSize: 11, color: Colors.grey, height: 1.4),
        ),
      ],
    );
  }
}
