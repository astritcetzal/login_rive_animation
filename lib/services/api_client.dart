import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'cart_service.dart';
import 'session_service.dart';
import 'supabase_auth_service.dart';

class ApiForbiddenException implements Exception {
  ApiForbiddenException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ApiServerException implements Exception {
  ApiServerException(this.statusCode, this.message);
  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  // Encapsulamiento: los getters leen el entorno de forma segura y centralizada
  static String get baseUrl => dotenv.env['BASE_URL'] ?? 'http://localhost:8090';

  static String get backendUsername => dotenv.env['BACKEND_USERNAME'] ?? '';

  static String get _backendPassword => dotenv.env['BACKEND_PASSWORD'] ?? '';

  static String? _token;
  static String currentRole = 'CLIENTE';

  static void assignDefaultRole(String? email) {
    SessionService.instance.setRoleFromEmail(email);
    currentRole = SessionService.instance.roleLabel;
  }

  static bool isNetworkError(Object error) {
    return error is TimeoutException ||
        error is http.ClientException ||
        error.runtimeType.toString().contains('SocketException');
  }

  static Map<String, String> get _authHeaders => {
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  static Map<String, String> get _jsonAuthHeaders => {
        'Content-Type': 'application/json',
        ..._authHeaders,
      };

  static Future<void> _ensureToken() async {
    if (_token == null) {
      await loginWithEnvCredentials();
    }
  }

  static Future<http.Response> _executeWithTokenRetry(
    Future<http.Response> Function() request,
  ) async {
    await _ensureToken();
    var response = await request();
    if (response.statusCode == 401 || response.statusCode == 403) {
      _token = null;
      await loginWithEnvCredentials();
      response = await request();
    }
    return response;
  }

  // Método sobrecargado o directo que usa las credenciales del entorno
  static Future<void> loginWithEnvCredentials() async {
    await login(backendUsername, _backendPassword);
  }

  static Future<void> login(String username, String password) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 6));

    if (response.statusCode == 200) {
      var token = response.body.trim();
      if (token.startsWith('"') && token.endsWith('"')) {
        token = token.substring(1, token.length - 1);
      }
      if (token.isEmpty) {
        throw ApiServerException(200, 'El servidor no devolvió un token');
      }
      _token = token;
      return;
    }

    if (response.statusCode == 401) {
      throw ApiServerException(401, 'Credenciales no válidas');
    }
    throw ApiServerException(
      response.statusCode,
      _extractServerMessage(response),
    );
  }

  static Future<List<dynamic>> getProducts() async {
    await _ensureToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/products'),
          headers: _authHeaders,
        )
        .timeout(const Duration(seconds: 6));
    return _decodeList(response);
  }

  static Future<List<dynamic>> getClients() async {
    await _ensureToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/clients'),
          headers: _authHeaders,
        )
        .timeout(const Duration(seconds: 6));
    return _decodeList(response);
  }

  static Future<dynamic> createClient(Map<String, dynamic> body) async {
    await _ensureToken();
    final response = await http
        .post(
          Uri.parse('$baseUrl/clients'),
          headers: _jsonAuthHeaders,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 6));
    return _decodeMutationResponse(response);
  }

  static Future<Map<String, dynamic>> syncClient({
    required String firebaseUid,
    required String email,
    required String nombre,
  }) async {
    final response = await _executeWithTokenRetry(
      () => http
          .post(
            Uri.parse('$baseUrl/clients/sync'),
            headers: _jsonAuthHeaders,
            body: jsonEncode({
              'firebaseUid': firebaseUid,
              'email': email,
              'nombre': nombre,
            }),
          )
          .timeout(const Duration(seconds: 6)),
    );
    final decoded = _decodeMutationResponse(response);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return <String, dynamic>{};
  }

  static int? _extractClientId(dynamic client) {
    if (client is! Map) return null;
    final rawId = client['idCliente'] ?? client['clientId'] ?? client['id'];
    if (rawId is int) return rawId;
    return int.tryParse(rawId?.toString() ?? '');
  }

  static Future<int> resolveCurrentClientId() async {
    final user = FirebaseAuth.instance.currentUser;
    final normalizedEmail = (user?.email ??
            SupabaseAuthService.instance.currentUserEmail ??
            '')
        .trim()
        .toLowerCase();
    final normalizedName = (user?.displayName ??
            SupabaseAuthService.instance.currentUserDisplayName ??
            '')
        .trim()
        .toLowerCase();

    final clients = await getClients();
    for (final client in clients) {
      if (client is! Map) continue;
      final clientEmail = (client['email'] ?? client['correo'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      final clientName = (client['name'] ?? client['nombre'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      final emailMatches =
          normalizedEmail.isNotEmpty && clientEmail == normalizedEmail;
      final nameMatches =
          normalizedName.isNotEmpty && clientName == normalizedName;

      if (emailMatches || nameMatches) {
        final id = _extractClientId(client);
        if (id != null) return id;
      }
    }

    for (final client in clients) {
      final id = _extractClientId(client);
      if (id != null) return id;
    }

    return 1;
  }

  static Future<List<dynamic>> getTables() async {
    await _ensureToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/tables'),
          headers: _authHeaders,
        )
        .timeout(const Duration(seconds: 6));
    return _decodeList(response);
  }

  static Future<List<dynamic>> getOrders() async {
    await _ensureToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/orders'),
          headers: _authHeaders,
        )
        .timeout(const Duration(seconds: 6));
    return _decodeList(response);
  }

  static Future<List<dynamic>> getOrdersByClient(int clientId) async {
    await _ensureToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/orders/client/$clientId'),
          headers: _authHeaders,
        )
        .timeout(const Duration(seconds: 6));
    if (response.statusCode == 404) return [];
    return _decodeList(response);
  }

  static Future<Map<String, dynamic>> getSalesReport() async {
    await _ensureToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/orders/reports/sales'),
          headers: _authHeaders,
        )
        .timeout(const Duration(seconds: 6));
    final decoded = _decodeMutationResponse(response);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return {};
  }

  static Future<dynamic> createOrder(Map<String, dynamic> body) async {
    await _ensureToken();
    final response = await http
        .post(
          Uri.parse('$baseUrl/orders'),
          headers: _jsonAuthHeaders,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 6));
    return _decodeMutationResponse(response);
  }

  static Future<Map<String, dynamic>> _fetchTableById(int tableId) async {
    final response = await _executeWithTokenRetry(
      () => http
          .get(
            Uri.parse('$baseUrl/tables/$tableId'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 6)),
    );

    if (response.statusCode == 200 && response.body.trim().isNotEmpty) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    }

    final tables = await getTables();
    for (final table in tables) {
      if (table is! Map) continue;
      final rawId = table['tableId'] ?? table['id'];
      final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      if (id == tableId) {
        return Map<String, dynamic>.from(table);
      }
    }

    return {'tableId': tableId};
  }

  static Future<void> setTableActive(int tableId, bool isActive) async {
    final currentTable = await _fetchTableById(tableId);
    final payload = <String, dynamic>{
      ...currentTable,
      'tableId': currentTable['tableId'] ?? tableId,
      'tableNumber':
          currentTable['tableNumber'] ?? currentTable['number'] ?? tableId,
      'location': currentTable['location'] ?? '',
      'seats': currentTable['seats'] ?? 4,
      'active': isActive,
    };

    final response = await _executeWithTokenRetry(
      () => http
          .put(
            Uri.parse('$baseUrl/tables/$tableId'),
            headers: _jsonAuthHeaders,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 6)),
    );
    _decodeMutationResponse(response);
  }

  static Future<dynamic> releaseTable(int tableId) async {
    await setTableActive(tableId, true);
  }

  static Future<dynamic> createProduct(Map<String, dynamic> body) async {
    final response = await _executeWithTokenRetry(
      () => http
          .post(
            Uri.parse('$baseUrl/products'),
            headers: _jsonAuthHeaders,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 6)),
    );
    return _decodeMutationResponse(response);
  }

  static Future<dynamic> updateProduct(
    int id,
    Map<String, dynamic> body,
  ) async {
    final response = await _executeWithTokenRetry(
      () => http
          .put(
            Uri.parse('$baseUrl/products/$id'),
            headers: _jsonAuthHeaders,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 6)),
    );
    return _decodeMutationResponse(response);
  }

  static Future<void> deleteProduct(int id) async {
    final response = await _executeWithTokenRetry(
      () => http
          .delete(
            Uri.parse('$baseUrl/products/$id'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 6)),
    );
    _decodeMutationResponse(response);
  }

  static dynamic _decodeMutationResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return null;
      return jsonDecode(response.body);
    }
    final rawMessage = 'HTTP ${response.statusCode}: ${response.body}';
    if (response.statusCode == 403) {
      throw ApiForbiddenException(rawMessage);
    }
    throw ApiServerException(response.statusCode, rawMessage);
  }

  static List<dynamic> _decodeList(http.Response response) {
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    }
    throw ApiServerException(
      response.statusCode,
      'HTTP ${response.statusCode}: ${response.body}',
    );
  }

  static String _extractServerMessage(http.Response response) {
    final body = response.body.trim();
    if (body.isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map) {
          final msg =
              decoded['message'] ?? decoded['error'] ?? decoded['detail'];
          if (msg != null && msg.toString().trim().isNotEmpty) {
            return msg.toString().trim();
          }
        }
      } catch (_) {
        return body;
      }
    }
    return 'El servidor respondió ${response.statusCode}';
  }

  static void logout() {
    _token = null;
    currentRole = 'CLIENTE';
    SessionService.instance.clear();
    CartService.instance.clear();
  }
}
