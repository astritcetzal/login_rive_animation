import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'api_client.dart';
import 'session_service.dart';
import 'supabase_auth_service.dart';

class AuthFailureException implements Exception {
  const AuthFailureException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

abstract class AuthServiceContract {
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<void> signInWithGoogle();

  Future<void> signInWithGitHub();

  Future<void> sendPasswordResetEmail(String email);

  Future<void> signOut();
}

class AuthService implements AuthServiceContract {
  AuthService({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
    SessionService? sessionService,
    SupabaseAuthService? supabaseAuthService,
    Future<void> Function()? backendLogin,
    void Function()? backendLogout,
    void Function(String? email)? assignDefaultRole,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn(),
        _sessionService = sessionService ?? SessionService.instance,
        _supabaseAuthService =
            supabaseAuthService ?? SupabaseAuthService.instance,
        _backendLogin = backendLogin ?? ApiClient.loginWithEnvCredentials,
        _backendLogout = backendLogout ?? ApiClient.logout,
        _assignDefaultRole = assignDefaultRole ?? ApiClient.assignDefaultRole;

  static final AuthService instance = AuthService();

  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final SessionService _sessionService;
  final SupabaseAuthService _supabaseAuthService;
  final Future<void> Function() _backendLogin;
  final void Function() _backendLogout;
  final void Function(String? email) _assignDefaultRole;

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(
        'Credenciales inválidas. Verifica tu correo y contraseña.',
        code: e.code,
      );
    } catch (_) {
      throw const AuthFailureException(
        'Credenciales inválidas. Verifica tu correo y contraseña.',
      );
    }

    await _syncBackendSession(email);
  }

  @override
  Future<void> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      throw const AuthFailureException('Inicio de sesión con Google cancelado.');
    }

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    await _firebaseAuth.signInWithCredential(credential);
    await _syncBackendSession(googleUser.email);
  }

  @override
  Future<void> signInWithGitHub() async {
    try {
      final githubProvider = GithubAuthProvider()..addScope('user:email');
      final userCredential = kIsWeb
          ? await _firebaseAuth.signInWithPopup(githubProvider)
          : await _firebaseAuth.signInWithProvider(githubProvider);

      await _syncBackendSession(userCredential.user?.email);
    } on FirebaseAuthException catch (e) {
      debugPrint('Error en GitHub Sign-In (${e.code}): ${e.message}');
      if (e.code == 'canceled' || e.code == 'web-context-canceled') {
        throw AuthFailureException(
          'Inicio de sesión con GitHub cancelado.',
          code: e.code,
        );
      }
      if (e.code == 'account-exists-with-different-credential') {
        throw AuthFailureException(
          'Ya existe una cuenta con ese correo usando otro método (Google o contraseña).',
          code: e.code,
        );
      }
      throw AuthFailureException(
        'Error con GitHub (${e.code}): ${e.message ?? 'Intenta de nuevo.'}',
        code: e.code,
      );
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      // user-not-found se trata como éxito para evitar enumeración (OWASP)
      if (e.code == 'user-not-found') return;
      if (e.code == 'invalid-email') {
        throw AuthFailureException(
          'El correo no tiene un formato válido.',
          code: e.code,
        );
      }
      if (e.code == 'too-many-requests') {
        throw AuthFailureException(
          'Demasiados intentos. Espera unos minutos.',
          code: e.code,
        );
      }
      throw AuthFailureException(
        'No pudimos enviar el enlace: ${e.message ?? e.code}',
        code: e.code,
      );
    } catch (_) {
      throw const AuthFailureException(
        'No pudimos conectar con Firebase. Intenta de nuevo.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    _backendLogout();
    await _firebaseAuth.signOut();
    try {
      await _supabaseAuthService.signOut();
    } catch (_) {}
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }

  Future<void> _syncBackendSession(String? email) async {
    try {
      await _backendLogin();
      await _sessionService.syncCurrentUser();
    } catch (e) {
      debugPrint('Spring Boot no disponible tras login: $e');
      _assignDefaultRole(email);
    }
  }
}
