import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Autenticación social gestionada por Supabase.
///
/// El proveedor OAuth crea automáticamente el registro en `auth.users`.
class SupabaseAuthService {
  SupabaseAuthService._();

  static final SupabaseAuthService instance = SupabaseAuthService._();

  SupabaseClient get client => Supabase.instance.client;

  Future<void> initialize() async {
    final url = (dotenv.env['SUPABASE_URL'] ?? '').trim();
    final anonKey = (dotenv.env['SUPABASE_ANON_KEY'] ?? '').trim();

    if (url.isEmpty || anonKey.isEmpty) {
      throw StateError(
        'Faltan SUPABASE_URL o SUPABASE_ANON_KEY en assets/.env/.env.',
      );
    }

    await Supabase.initialize(url: url, anonKey: anonKey);
  }

  Future<bool> signInWithGitHub() {
    return client.auth.signInWithOAuth(
      OAuthProvider.github,
      redirectTo: kIsWeb ? null : _redirectUrl,
      scopes: 'read:user user:email',
      authScreenLaunchMode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
    );
  }

  Stream<AuthState> get onAuthStateChange => client.auth.onAuthStateChange;

  User? get currentUser => client.auth.currentUser;

  String? get currentUserId => currentUser?.id;

  String? get currentUserEmail => currentUser?.email;

  String? get currentUserDisplayName {
    final meta = currentUser?.userMetadata;
    if (meta == null) return null;
    for (final key in const [
      'full_name',
      'name',
      'user_name',
      'preferred_username',
    ]) {
      final value = meta[key]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  String? get currentUserAvatarUrl {
    final meta = currentUser?.userMetadata;
    if (meta == null) return null;
    for (final key in const ['avatar_url', 'picture']) {
      final value = meta[key]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  DateTime? get currentUserCreatedAt {
    final raw = currentUser?.createdAt;
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> signOut() => client.auth.signOut();

  String get _redirectUrl {
    final configured = (dotenv.env['SUPABASE_REDIRECT_URL'] ?? '').trim();
    if (configured.isNotEmpty) return configured;
    return 'io.supabase.flutterquickstart://login-callback/';
  }
}
