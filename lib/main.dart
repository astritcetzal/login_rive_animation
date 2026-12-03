import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'services/api_client.dart';
import 'services/session_service.dart';
import 'services/supabase_auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';
Future<void> main() async {
  // Encender el puente nativo antes de usar Firebase
  WidgetsFlutterBinding.ensureInitialized();

//cargar las variables desde .env
await dotenv.load(fileName: 'assets/.env/.env');
  try {
    await SupabaseAuthService.instance.initialize();
  } catch (e) {
    debugPrint('Supabase no inicializado: $e');
  }
  // Inicializar Firebase usando las credenciales de firebase_options.dart
  await Firebase.initializeApp(
    options:kIsWeb ?  firebaseOptions: android);

  if (FirebaseAuth.instance.currentUser != null ||
      SupabaseAuthService.instance.currentUserId != null) {
    try {
      await ApiClient.loginWithEnvCredentials();
      await SessionService.instance.syncCurrentUser();
    } catch (e) {
      debugPrint('No se pudo sincronizar la sesión al arrancar: $e');
    }
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Cocina Mexicana',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF9FAF7),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6BB359),
          primary: const Color(0xFF6BB359),
          onPrimary: Colors.white,
          secondary: const Color(0xFFF2A93B),
          onSecondary: const Color(0xFF1E241E),
          surface: const Color(0xFFFFFFFF),
          onSurface: const Color(0xFF1E241E),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF9FAF7),
          foregroundColor: Color(0xFF1E241E),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFFFFFFFF),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFFE5EAE2)),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: const Color(0xFFF9FAF7),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFFFFFFF),
          hintStyle: const TextStyle(color: Color(0xFF5F6B5E)),
          labelStyle: const TextStyle(color: Color(0xFF5F6B5E)),
          prefixIconColor: const Color(0xFF5F6B5E),
          suffixIconColor: const Color(0xFF5F6B5E),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE5EAE2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE5EAE2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF6BB359), width: 1.6),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6BB359),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF6BB359),
            foregroundColor: Colors.white,
          ),
        ),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(color: Color(0xFF1E241E)),
          titleLarge: TextStyle(color: Color(0xFF1E241E)),
          titleMedium: TextStyle(color: Color(0xFF1E241E)),
          bodyLarge: TextStyle(color: Color(0xFF1E241E)),
          bodyMedium: TextStyle(color: Color(0xFF5F6B5E)),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}
