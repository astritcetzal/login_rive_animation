import 'package:flutter/foundation.dart';

enum UserRole { admin, client }

/// Servicio encargado de mantener el rol del usuario autenticado (ADMIN / CLIENTE).
class SessionService extends ChangeNotifier {
  SessionService._();

  static final SessionService instance = SessionService._();

  UserRole _role = UserRole.client;
  final Map<String, Set<int>> _userOrderIds = {};

  UserRole get role => _role;
  bool get isAdmin => _role == UserRole.admin;
  String get roleLabel => isAdmin ? 'ADMIN' : 'CLIENTE';

  void registerUserOrder(String? uid, int orderId) {
    final key = (uid ?? '').trim();
    if (key.isEmpty) return;
    _userOrderIds.putIfAbsent(key, () => <int>{}).add(orderId);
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
    notifyListeners();
  }
}
