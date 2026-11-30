import 'package:flutter/foundation.dart';

enum UserRole { admin, client }

/// Servicio encargado de mantener el rol del usuario autenticado (ADMIN / CLIENTE).
class SessionService extends ChangeNotifier {
  SessionService._();

  static final SessionService instance = SessionService._();

  UserRole _role = UserRole.client;
  final Map<String, Set<int>> _userOrderIds = {};
  final Map<String, List<Map<String, dynamic>>> _sessionOrders = {};

  UserRole get role => _role;
  bool get isAdmin => _role == UserRole.admin;
  String get roleLabel => isAdmin ? 'ADMIN' : 'CLIENTE';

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
    notifyListeners();
  }

  void reset() {
    _role = UserRole.client;
    _userOrderIds.clear();
    _sessionOrders.clear();
    notifyListeners();
  }
}
