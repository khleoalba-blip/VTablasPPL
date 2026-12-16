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
abstract interface class AsesorCompletionClient {
  Future<String> completar({
    required String model,
    required String system,
    required String user,
    int maxTokens = 700,
    double temperature = 0.2,
  });
}

class NvidiaClient implements AsesorCompletionClient {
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
      maxTokens: 256,
      temperature: 1,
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

    final esLightning = model == NvidiaConfig.modeloAvanzado;
    final payload = <String, dynamic>{
      'model': model,
      'messages': <Map<String, String>>[
        <String, String>{'role': 'system', 'content': system},
        <String, String>{'role': 'user', 'content': user},
      ],
      'max_tokens': maxTokens,
      'temperature': esLightning ? 1.0 : temperature.clamp(0.0, 2.0),
      'stream': false,
      // Bolt puede devolver el razonamiento separado y dejar content vacío.
      // Desactivarlo en esta integración garantiza texto final para el usuario.
      'chat_template_kwargs': <String, dynamic>{
        'enable_thinking': esLightning,
      },
    };

    if (esLightning) {
      // El presupuesto de razonamiento no debe superar el límite total
      // de tokens, especialmente en la prueba corta de conexión.
      payload['reasoning_budget'] = (maxTokens ~/ 2).clamp(1, 512);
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
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 60));
    } on http.ClientException {
      throw const NvidiaApiException(
          'No se pudo conectar con NVIDIA. Revisa tu conexión.');
    } on Exception catch (error) {
      if (error.toString().contains('TimeoutException')) {
        throw const NvidiaApiException(
            'NVIDIA tardó demasiado en responder. Inténtalo más tarde.');
      }
      rethrow;
    }

    if (response.statusCode == 202) {
      throw const NvidiaApiException(
          'NVIDIA aceptó la solicitud, pero dejó el resultado pendiente. Inténtalo de nuevo.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw NvidiaApiException(
        _mensajeError(response.statusCode, response.body),
        statusCode: response.statusCode,
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('La respuesta no es un objeto JSON.');
      }
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) {
        throw const FormatException('La respuesta no contiene choices.');
      }
      final first = choices.first;
      if (first is! Map<String, dynamic>) {
        throw const FormatException('La primera opción no es válida.');
      }
      final message = first['message'];
      if (message is! Map<String, dynamic>) {
        throw const FormatException('La respuesta no contiene message.');
      }

      final content = _extraerTexto(message['content']);
      if (content.isNotEmpty) return content;

      // No mostramos reasoning_content: es razonamiento interno, no la
      // respuesta final. Si no existe content, informamos claramente.
      throw const FormatException('La respuesta final llegó vacía.');
    } on FormatException {
      throw const NvidiaApiException(
          'NVIDIA respondió, pero no entregó texto final reconocible. Vuelve a probar.');
    } on TypeError {
      throw const NvidiaApiException(
          'NVIDIA devolvió una respuesta incompleta.');
    }
  }

  String _extraerTexto(dynamic content) {
    if (content is String) return content.trim();
    if (content is List) {
      final partes = <String>[];
      for (final part in content) {
        if (part is Map<String, dynamic> && part['text'] is String) {
          final text = (part['text'] as String).trim();
          if (text.isNotEmpty) partes.add(text);
        }
      }
      return partes.join('\n').trim();
    }
    return '';
  }

  String _mensajeError(int status, String body) {
    String? detalle;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        detalle = (decoded['detail'] ??
                decoded['message'] ??
                decoded['title'])
            ?.toString();
      }
    } catch (_) {
      // El cuerpo de error puede no ser JSON.
    }
    final suffix = detalle == null || detalle.isEmpty
        ? ''
        : ' Detalle NVIDIA: $detalle';
    switch (status) {
      case 400:
        return 'Solicitud no válida (400). Revisa los parámetros enviados.$suffix';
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
        return 'NVIDIA respondió con error ($status).$suffix';
    }
  }

  void close() => _http.close();
}
