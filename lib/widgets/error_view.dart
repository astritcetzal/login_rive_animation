import 'package:flutter/material.dart';

/// Pantalla amigable que se muestra cuando una petición a la API falla.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.onRetry,
    this.title = 'Servidor no disponible',
    this.message,
  });

  /// Acción que se ejecuta al presionar el botón "Reintentar".
  final VoidCallback onRetry;

  /// Título principal de la vista de error.
  final String title;

  /// Mensaje opcional para dar más contexto al usuario.
  final String? message;

  static const Color _espresso = Color(0xFF331B24);
  static const Color _titleDark = Color(0xFF1E1E1E);
  static const Color _mutedGray = Color(0xFF6E6E73);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFFF5E8EC),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                size: 56,
                color: _espresso,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _titleDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message ??
                  'No pudimos conectar con el servidor.\n'
                      'Verifica que esté encendido e inténtalo de nuevo.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: _mutedGray,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: _espresso,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text(
                'Reintentar',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
