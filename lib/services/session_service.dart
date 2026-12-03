import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'api_client.dart';
import 'supabase_auth_service.dart';

enum UserRole { admin, client }

/// Servicio encargado de mantener el perfil sincronizado y rol del usuario (ADMIN / CLIENTE).
class SessionService extends ChangeNotifier {
  SessionService._();

  static final SessionService instance = SessionService._();

  int? _idCliente;
  bool _isAdmin = false;
  String? _firebaseUid;
  UserRole _role = UserRole.client;
  final Map<String, Set<int>> _userOrderIds = {};
  final Map<String, List<Map<String, dynamic>>> _sessionOrders = {};

  int? get idCliente => _idCliente;
  bool get isAdmin => _isAdmin;
  String? get firebaseUid => _firebaseUid;
  UserRole get role => _role;
  String get roleLabel => isAdmin ? 'ADMIN' : 'CLIENTE';

  /// Sincroniza el usuario autenticado (Firebase o Supabase/X) con Spring Boot (`POST /clients/sync`)
  /// y almacena en memoria `idCliente`, `isAdmin` y `firebaseUid`.
  Future<void> syncCurrentUser() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    final supabaseUser = SupabaseAuthService.instance.currentUser;

    final String uid;
    final String email;
    final String? rawDisplayName;

    if (firebaseUser != null) {
      uid = firebaseUser.uid;
      email = firebaseUser.email ?? '';
      rawDisplayName = firebaseUser.displayName;
    } else if (supabaseUser != null) {
      uid = supabaseUser.id;
      email = SupabaseAuthService.instance.currentUserEmail ?? '';
      rawDisplayName = SupabaseAuthService.instance.currentUserDisplayName;
    } else {
      clear();
      return;
    }

    _firebaseUid = uid;

    final String nombre =
        (rawDisplayName != null && rawDisplayName.trim().isNotEmpty)
            ? rawDisplayName.trim()
            : (email.isNotEmpty ? email.split('@').first : 'Cliente');

    final Map<String, dynamic> data;
    try {
      data = await ApiClient.syncClient(
        firebaseUid: uid,
        email: email,
        nombre: nombre,
      );
    } catch (e) {
      throw Exception('Error en POST /clients/sync: $e');
    }

    final rawId = data['idCliente'] ?? data['clientId'] ?? data['id'];
    _idCliente = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');

    final dynamic rawIsAdmin = data['isAdmin'] ?? data['admin'];
    if (rawIsAdmin is bool) {
      _isAdmin = rawIsAdmin;
    } else {
      final roleStr =
          (data['role'] ?? data['rol'] ?? '').toString().trim().toUpperCase();
      _isAdmin = roleStr == 'ADMIN';
    }

    _role = _isAdmin ? UserRole.admin : UserRole.client;
    ApiClient.currentRole = roleLabel;
    notifyListeners();
  }

  void registerUserOrder(String? uid, int orderId) {
    final key = (uid ?? '').trim();
    if (key.isEmpty) return;
    _userOrderIds.putIfAbsent(key, () => <int>{}).add(orderId);
  }

  void addSessionOrder(String? uid, Map<String, dynamic> order) {
    final key = (uid ?? '').trim();
    if (key.isEmpty) return;
    _sessionOrders.putIfAbsent(key, () => <Map<String, dynamic>>[]).insert(
          0,
          order,
        );
  }

  List<Map<String, dynamic>> sessionOrdersForUser(String? uid) {
    final key = (uid ?? '').trim();
    if (key.isEmpty) return const <Map<String, dynamic>>[];
    return List<Map<String, dynamic>>.unmodifiable(
      _sessionOrders[key] ?? const <Map<String, dynamic>>[],
    );
  }

  Set<int> orderIdsForUser(String? uid) {
    final key = (uid ?? '').trim();
    if (key.isEmpty) return const <int>{};
    return Set<int>.unmodifiable(_userOrderIds[key] ?? const <int>{});
  }

  void setRoleFromEmail(String? email, {String? backendRole}) {
    final normalizedBackendRole = (backendRole ?? '').trim().toUpperCase();
    if (normalizedBackendRole == 'ADMIN') {
      _role = UserRole.admin;
    } else if (normalizedBackendRole == 'CLIENTE' ||
        normalizedBackendRole == 'CLIENT') {
      _role = UserRole.client;
    } else {
      final normalizedEmail = (email ?? '').trim().toLowerCase();
      _role = normalizedEmail.contains('admin')
          ? UserRole.admin
          : UserRole.client;
    }
    _isAdmin = _role == UserRole.admin;
    notifyListeners();
  }

  void clear() {
    _idCliente = null;
    _isAdmin = false;
    _firebaseUid = null;
    _role = UserRole.client;
    _userOrderIds.clear();
    _sessionOrders.clear();
    notifyListeners();
  }

  void reset() => clear();
}
