import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Credenciales y preferencias privadas de NVIDIA NIM.
class NvidiaConfig {
  NvidiaConfig({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _keyApiKey = 'nvidia_api_key';
  static const String _keyModel = 'nvidia_model';

  static const String modeloRapido = 'nvidia/nemotron-3.5-bolt-e4b';
  static const String modeloAvanzado = 'nvidia/nemotron-3.5-lightning-30b-a3b';

  static const Map<String, String> modelos = <String, String>{
    modeloRapido: 'Nemotron 3.5 Bolt E4B · rápido',
    modeloAvanzado: 'Nemotron 3.5 Lightning 30B-A3B · avanzado',
  };

  final FlutterSecureStorage _storage;

  Future<String?> leerApiKey() => _storage.read(key: _keyApiKey);

  Future<bool> tieneApiKey() async =>
      (await leerApiKey())?.trim().isNotEmpty ?? false;

  Future<void> guardarApiKey(String value) async {
    final key = value.trim();
    if (key.isEmpty) throw ArgumentError('La API Key está vacía.');
    await _storage.write(key: _keyApiKey, value: key);
  }

  Future<void> eliminarApiKey() => _storage.delete(key: _keyApiKey);

  Future<String> leerModelo() async =>
      await _storage.read(key: _keyModel) ?? modeloRapido;

  Future<void> guardarModelo(String model) async {
    if (!modelos.containsKey(model)) {
      throw ArgumentError('Modelo NVIDIA no reconocido.');
    }
    await _storage.write(key: _keyModel, value: model);
  }
}
