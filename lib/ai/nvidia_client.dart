import 'dart:convert';

import 'package:http/http.dart' as http;

import 'nvidia_config.dart';

class NvidiaApiException implements Exception {
  const NvidiaApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Cliente directo OpenAI-compatible para NVIDIA NIM.
class NvidiaClient {
  NvidiaClient({
    required this.config,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  static final Uri _endpoint =
      Uri.parse('https://integrate.api.nvidia.com/v1/chat/completions');

  final NvidiaConfig config;
  final http.Client _http;

  Future<String> probarConexion({String? model}) async {
    return completar(
      model: model ?? NvidiaConfig.modeloRapido,
      system: 'Eres un asistente técnico. Responde de forma breve.',
      user: 'Responde exactamente: CONEXION NVIDIA OK',
      maxTokens: 48,
      temperature: 0,
    );
  }

  Future<String> completar({
    required String model,
    required String system,
    required String user,
    int maxTokens = 700,
    double temperature = 0.2,
  }) async {
    final apiKey = await config.leerApiKey();
    if (apiKey == null || apiKey.trim().isEmpty) {
      throw const NvidiaApiException('Primero guarda tu API Key de NVIDIA.');
    }
    if (!NvidiaConfig.modelos.containsKey(model)) {
      throw const NvidiaApiException('El modelo seleccionado no está permitido.');
    }

    http.Response response;
    try {
      response = await _http
          .post(
            _endpoint,
            headers: <String, String>{
              'Authorization': 'Bearer ${apiKey.trim()}',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(<String, dynamic>{
              'model': model,
              'messages': <Map<String, String>>[
                <String, String>{'role': 'system', 'content': system},
                <String, String>{'role': 'user', 'content': user},
              ],
              'max_tokens': maxTokens,
              'temperature': temperature,
              'stream': false,
            }),
          )
          .timeout(const Duration(seconds: 45));
    } on http.ClientException {
      throw const NvidiaApiException('No se pudo conectar con NVIDIA. Revisa tu conexión.');
    } on Exception catch (error) {
      if (error.toString().contains('TimeoutException')) {
        throw const NvidiaApiException('NVIDIA tardó demasiado en responder. Inténtalo más tarde.');
      }
      rethrow;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw NvidiaApiException(_mensajeError(response.statusCode),
          statusCode: response.statusCode);
    }

    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = decoded['choices'] as List<dynamic>;
      final first = choices.first as Map<String, dynamic>;
      final message = first['message'] as Map<String, dynamic>;
      final content = message['content'];
      if (content is String && content.trim().isNotEmpty) return content.trim();
      throw const FormatException('Respuesta vacía');
    } on FormatException {
      throw const NvidiaApiException('NVIDIA devolvió una respuesta con formato inesperado.');
    } on TypeError {
      throw const NvidiaApiException('NVIDIA devolvió una respuesta incompleta.');
    }
  }

  String _mensajeError(int status) {
    switch (status) {
      case 400:
        return 'Solicitud no válida (400). Revisa el modelo y vuelve a intentarlo.';
      case 401:
        return 'API Key no válida (401). Comprueba la clave en NVIDIA.';
      case 403:
        return 'Tu cuenta no tiene permiso para este modelo (403).';
      case 404:
        return 'El modelo o endpoint no está disponible (404).';
      case 429:
        return 'NVIDIA limitó temporalmente las solicitudes (429). Espera antes de reintentar.';
      default:
        if (status >= 500) {
          return 'NVIDIA presenta un problema temporal ($status). Inténtalo más tarde.';
        }
        return 'NVIDIA respondió con error ($status).';
    }
  }

  void close() => _http.close();
}
