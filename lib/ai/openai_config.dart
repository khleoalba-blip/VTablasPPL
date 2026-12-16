import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Credencial y modelo OpenAI BYOK. La clave permanece en Keystore/Keychain.
class OpenAiConfig {
  OpenAiConfig({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _keyApiKey = 'openai_api_key';
  static const String _keyModel = 'openai_model';
  static const String modeloEconomico = 'gpt-6-luna';
  static const String modeloEquilibrado = 'gpt-6.1-terra';
  static const Map<String, String> modelos = <String, String>{
    modeloEconomico: 'GPT-6 Luna · económico',
    modeloEquilibrado: 'GPT-6.1 Terra · avanzado',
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
      await _storage.read(key: _keyModel) ?? modeloEconomico;
  Future<void> guardarModelo(String model) async {
    if (!modelos.containsKey(model)) {
      throw ArgumentError('Modelo OpenAI no reconocido.');
    }
    await _storage.write(key: _keyModel, value: model);
  }
}
