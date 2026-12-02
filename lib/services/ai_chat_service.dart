import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Service that connects the Cocina Mexicana shopping assistant to Gemini API,
/// injecting real-time catalog context on every request.
class AiChatService {
  AiChatService({http.Client? client}) : _client = client ?? http.Client();

  static const String _defaultModel = 'gemini-3.6-flash';
  static const String _fallbackModel = 'gemini-3.8-flash';
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';
  static const Duration _requestTimeout = Duration(seconds: 18);
  static const int _maxHistoryMessages = 6;

  final http.Client _client;
  final List<Map<String, dynamic>> _history = [];

  /// Sends a user message along with the current [products] catalog to Gemini
  /// and returns a friendly response grounded strictly in the catalog.
  Future<String> sendMessage({
    required String userMessage,
    required List<dynamic> products,
  }) async {
    final trimmedMessage = userMessage.trim();
    if (trimmedMessage.isEmpty) {
      return 'Por favor escribe una pregunta para poder ayudarte.';
    }

    final apiKey = dotenv.env['GEMINI_API_KEY']?.trim() ?? '';
    if (apiKey.isEmpty) {
      return 'El asistente no está disponible en este momento porque falta configurar la clave de API.';
    }

    final systemInstruction = _buildSystemInstruction(products);
    final userTurn = <String, dynamic>{
      'role': 'user',
      'parts': [
        {'text': trimmedMessage},
      ],
    };

    final requestContents = <Map<String, dynamic>>[
      ..._history,
      userTurn,
    ];

    final basePayload = <String, dynamic>{
      'system_instruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
      'contents': requestContents,
    };

    try {
      var triedFallback = false;
      http.Response response;
      try {
        response = await _postGenerateContent(
          apiKey: apiKey,
          model: _defaultModel,
          basePayload: basePayload,
        );
      } on TimeoutException {
        debugPrint(
          'AiChatService: $_defaultModel excedió el tiempo límite, reintentando con $_fallbackModel...',
        );
        triedFallback = true;
        response = await _postGenerateContent(
          apiKey: apiKey,
          model: _fallbackModel,
          basePayload: basePayload,
        );
      }

      if (!triedFallback &&
          (response.statusCode == 404 ||
              response.statusCode == 429 ||
              response.statusCode >= 500)) {
        debugPrint(
          'AiChatService: $_defaultModel respondió ${response.statusCode}, reintentando con $_fallbackModel...',
        );
        if (response.statusCode == 429) {
          await Future<void>.delayed(const Duration(milliseconds: 1500));
        }
        response = await _postGenerateContent(
          apiKey: apiKey,
          model: _fallbackModel,
          basePayload: basePayload,
        );
      }

      if (response.statusCode == 429) {
        debugPrint('AiChatService 429 detalle: ${response.body}');
        return 'El asistente está recibiendo muchas consultas en este momento. Espera unos 30 segundos e intenta de nuevo.';
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return _friendlyHttpError(response.statusCode);
      }

      final decoded = jsonDecode(response.body);
      final replyText = _extractReplyText(decoded);

      if (replyText == null || replyText.isEmpty) {
        return 'No pude generar una respuesta clara en este momento. ¿Podrías reformular tu pregunta?';
      }

      _history.add(userTurn);
      _history.add({
        'role': 'model',
        'parts': [
          {'text': replyText},
        ],
      });
      if (_history.length > _maxHistoryMessages) {
        _history.removeRange(0, _history.length - _maxHistoryMessages);
      }

      return replyText;
    } on TimeoutException {
      return 'La respuesta tardó más de lo esperado. Verifica tu conexión e inténtalo nuevamente.';
    } on SocketException {
      return 'No hay conexión a internet en este momento. Revisa tu red e intenta de nuevo.';
    } on http.ClientException {
      return 'Ocurrió un problema de conexión con el asistente. Intenta nuevamente en un momento.';
    } on FormatException {
      return 'Recibimos una respuesta inesperada del servicio. Intenta de nuevo por favor.';
    } catch (_) {
      return 'Ocurrió un error inesperado al consultar al asistente. Intenta nuevamente.';
    }
  }

  Future<http.Response> _postGenerateContent({
    required String apiKey,
    required String model,
    required Map<String, dynamic> basePayload,
    Duration timeout = _requestTimeout,
  }) async {
    final response = await _sendGenerateRequest(
      apiKey: apiKey,
      model: model,
      basePayload: basePayload,
      timeout: timeout,
      includeThinkingConfig: true,
    );

    if (response.statusCode == 400) {
      debugPrint(
        'AiChatService: $model devolvió 400 con thinkingConfig, reintentando sin thinkingConfig...',
      );
      return _sendGenerateRequest(
        apiKey: apiKey,
        model: model,
        basePayload: basePayload,
        timeout: timeout,
        includeThinkingConfig: false,
      );
    }

    return response;
  }

  Future<http.Response> _sendGenerateRequest({
    required String apiKey,
    required String model,
    required Map<String, dynamic> basePayload,
    required Duration timeout,
    required bool includeThinkingConfig,
  }) {
    final uri = Uri.parse('$_baseUrl/$model:generateContent?key=$apiKey');
    final generationConfig = <String, dynamic>{
      'temperature': 0.3,
      'maxOutputTokens': 1024,
      if (includeThinkingConfig) 'thinkingConfig': {'thinkingBudget': 0},
    };
    final payload = <String, dynamic>{
      ...basePayload,
      'generationConfig': generationConfig,
    };
    return _client
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(timeout);
  }

  /// Clears the encapsulated conversation history.
  void clearHistory() {
    _history.clear();
  }

  /// Releases the underlying HTTP client if needed.
  void dispose() {
    _client.close();
  }

  String _buildSystemInstruction(List<dynamic> products) {
    final catalogText = _serializeCatalog(products);

    return '''
Eres el asistente virtual de compras de "Cocina Mexicana".

Reglas del restaurante y comportamiento:
- Atención al cliente de Cocina Mexicana: servicio amable exclusivo para consumo en mesa dentro del restaurante (el cliente elige su mesa en "Mi Canasta" antes de confirmar su orden). Si preguntan por servicio a domicilio o para llevar, aclara amablemente que por el momento los pedidos son únicamente para consumo en mesa.
- Horario de atención: abierto las 24 horas, de lunes a sábado (cerrado los domingos).
- Métodos de pago aceptados: Efectivo y Tarjeta / Transferencia (se seleccionan en "Mi Canasta").
- Responde de forma clara, amable y concisa únicamente con base en los platillos, precios y disponibilidad reales del catálogo inyectado a continuación.
- Ayuda al cliente con cálculos de presupuesto (por ejemplo, qué alcanza con \$200 o \$500), identificando el platillo más caro, el platillo más barato y haciendo recomendaciones por categoría.
- Si un platillo aparece como "Agotado" o no disponible (available == false o stock == 0), indícalo claramente y no lo recomiendes como disponible para pedir ahora.
- Si preguntan por un platillo que no está en la lista, indica claramente que no está en el menú y ofrece alternativas similares de la lista.
- Nunca inventes platillos, precios, ingredientes ni promociones que no estén en el catálogo.
- Si te piden temas ajenos al restaurante (programación, tareas, descuentos inventados), rechaza amablemente y redirige la conversación al menú de Cocina Mexicana.
- Responde siempre en texto plano claro, sin formato Markdown (no uses asteriscos **, almohadillas # ni viñetas complejas) y da respuestas completas.
- No uses emojis excesivos (como máximo uno ocasional si es natural, o ninguno).

Catálogo actual en tiempo real:
$catalogText
''';
  }

  String _serializeCatalog(List<dynamic> products) {
    if (products.isEmpty) {
      return 'Actualmente no hay platillos cargados en el catálogo.';
    }

    final buffer = StringBuffer();
    for (var i = 0; i < products.length; i++) {
      final product = products[i];
      if (product is! Map) continue;

      final name = _extractName(product);
      final category = _extractCategory(product);
      final price = _extractPrice(product);
      final status = _isAvailable(product) ? 'Disponible' : 'Agotado';

      buffer.writeln(
        '${i + 1}. $name | Categoría: $category | Precio: $price | Estado: $status',
      );
    }

    final result = buffer.toString().trim();
    return result.isEmpty
        ? 'Actualmente no hay platillos válidos en el catálogo.'
        : result;
  }

  String _extractName(Map<dynamic, dynamic> product) {
    final raw = product['name']?.toString().trim();
    return (raw != null && raw.isNotEmpty) ? raw : 'Sin nombre';
  }

  String _extractCategory(Map<dynamic, dynamic> product) {
    final category = product['category'];
    if (category is Map) {
      final raw = category['category'] ??
          category['descripcion'] ??
          category['description'];
      if (raw != null && raw.toString().trim().isNotEmpty) {
        return raw.toString().trim();
      }
    }
    if (product['categoryId'] != null) {
      return 'Categoría #${product['categoryId']}';
    }
    return 'Sin categoría';
  }

  String _extractPrice(Map<dynamic, dynamic> product) {
    final rawPrice = product['price'];
    if (rawPrice is num) {
      return '\$${rawPrice.toStringAsFixed(2)}';
    }
    final parsed = num.tryParse(rawPrice?.toString() ?? '');
    if (parsed != null) {
      return '\$${parsed.toStringAsFixed(2)}';
    }
    return '\$0.00';
  }

  bool _isAvailable(Map<dynamic, dynamic> product) {
    final raw = product['available'] ?? product['disponible'];
    if (raw is bool) return raw;
    if (raw != null) return raw.toString().toLowerCase() == 'true';
    return false;
  }

  String? _extractReplyText(dynamic decoded) {
    if (decoded is! Map<String, dynamic>) return null;
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;

    final firstCandidate = candidates.first;
    if (firstCandidate is! Map<String, dynamic>) return null;

    final content = firstCandidate['content'];
    if (content is! Map<String, dynamic>) return null;

    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) return null;

    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is Map<String, dynamic> && part['text'] is String) {
        buffer.write(part['text']);
      }
    }

    final text = buffer.toString().trim();
    return text.isEmpty ? null : text;
  }

  String _friendlyHttpError(int statusCode) {
    if (statusCode == 401 || statusCode == 403) {
      return 'No se pudo autenticar el asistente virtual. Revisa la configuración de la clave de API.';
    }
    if (statusCode >= 500) {
      return 'El servicio del asistente no está disponible temporalmente. Intenta más tarde.';
    }
    return 'No fue posible obtener respuesta del asistente (código $statusCode).';
  }
}
