import 'dart:convert';

import 'package:http/http.dart' as http;

import 'nvidia_client.dart';
import 'openai_config.dart';

/// Cliente oficial OpenAI Responses API. No comparte credenciales con NVIDIA.
class OpenAiClient implements AsesorCompletionClient {
  OpenAiClient({required this.config, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  static final Uri _endpoint = Uri.parse('https://api.openai.com/v1/responses');
  final OpenAiConfig config;
  final http.Client _http;

  Future<String> probarConexion({String? model}) => completar(
        model: model ?? OpenAiConfig.modeloEconomico,
        system: 'Eres un asistente técnico. Responde brevemente.',
        user: 'Responde exactamente: CONEXION OPENAI OK',
        maxTokens: 100,
      );

  @override
  Future<String> completar({
    required String model,
    required String system,
    required String user,
    int maxTokens = 700,
    double temperature = 0.2,
  }) async {
    final key = await config.leerApiKey();
    if (key == null || key.trim().isEmpty) {
      throw const NvidiaApiException('Primero guarda tu API Key de OpenAI.');
    }
    if (!OpenAiConfig.modelos.containsKey(model)) {
      throw const NvidiaApiException('El modelo OpenAI seleccionado no está permitido.');
    }

    http.Response response;
    try {
      response = await _http.post(
        _endpoint,
        headers: <String, String>{
          'Authorization': 'Bearer ${key.trim()}',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(<String, dynamic>{
          'model': model,
          'instructions': system,
          'input': user,
          'max_output_tokens': maxTokens,
        }),
      ).timeout(const Duration(seconds: 60));
    } on http.ClientException {
      throw const NvidiaApiException('No se pudo conectar con OpenAI. Revisa tu conexión.');
    } on Exception catch (error) {
      if (error.toString().contains('TimeoutException')) {
        throw const NvidiaApiException('OpenAI tardó demasiado en responder. Inténtalo más tarde.');
      }
      rethrow;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw NvidiaApiException(_mensajeError(response.statusCode, response.body),
          statusCode: response.statusCode);
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      final status = decoded['status'];
      if (status != null && status != 'completed') {
        throw const NvidiaApiException('OpenAI no completó la respuesta. Inténtalo de nuevo.');
      }
      final direct = decoded['output_text'];
      if (direct is String && direct.trim().isNotEmpty) return direct.trim();

      final output = decoded['output'];
      if (output is List) {
        final parts = <String>[];
        for (final item in output) {
          if (item is! Map || item['content'] is! List) continue;
          for (final part in item['content'] as List) {
            if (part is Map && part['type'] == 'output_text' && part['text'] is String) {
              parts.add((part['text'] as String).trim());
            }
          }
        }
        final text = parts.where((part) => part.isNotEmpty).join('\n');
        if (text.isNotEmpty) return text;
      }
      throw const FormatException();
    } on FormatException {
      throw const NvidiaApiException('OpenAI respondió, pero no entregó texto final reconocible.');
    } on TypeError {
      throw const NvidiaApiException('OpenAI devolvió una respuesta incompleta.');
    }
  }

  String _mensajeError(int status, String body) {
    String? detail;
    try {
      final data = jsonDecode(body);
      if (data is Map<String, dynamic>) {
        final error = data['error'];
        if (error is Map) detail = error['message']?.toString();
      }
    } catch (_) {}
    switch (status) {
      case 400: return 'Solicitud no válida para OpenAI (400). ${detail ?? ""}';
      case 401: return 'API Key de OpenAI no válida (401). Comprueba la clave.';
      case 403: return 'Tu cuenta OpenAI no tiene permiso para este modelo (403).';
      case 404: return 'El modelo o endpoint OpenAI no está disponible (404).';
      case 429: return 'OpenAI limitó temporalmente las solicitudes (429). Revisa cuota y facturación.';
      default:
        if (status >= 500) return 'OpenAI presenta un problema temporal ($status).';
        return 'OpenAI respondió con error ($status). ${detail ?? ""}';
    }
  }

  void close() => _http.close();
}
