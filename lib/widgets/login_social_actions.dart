import 'package:flutter/material.dart';
import 'google_logo.dart';

class LoginSocialActions extends StatelessWidget {
  const LoginSocialActions({
    super.key,
    required this.width,
    required this.isLoading,
    required this.onGoogleSignIn,
    required this.onGitHubSignIn,
    required this.onSignUpTap,
  });

  final double width;
  final bool isLoading;
  final VoidCallback onGoogleSignIn;
  final VoidCallback onGitHubSignIn;
  final VoidCallback onSignUpTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Row(
          children: [
            Expanded(
              child: Divider(color: Color(0xFFE5EAE2), thickness: 1),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'o',
                style: TextStyle(
                  color: Color(0xFF5F6B5E),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: Divider(color: Color(0xFFE5EAE2), thickness: 1),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: width,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: isLoading ? null : onGoogleSignIn,
            style: OutlinedButton.styleFrom(
              backgroundColor: const Color(0xFFFFFFFF),
              foregroundColor: const Color(0xFF1E241E),
              side: const BorderSide(color: Color(0xFFDCE3D9), width: 1.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            icon: const GoogleLogo(size: 20),
            label: const Text(
              'Continuar con Google',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E241E),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: width,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: isLoading ? null : onGitHubSignIn,
            style: OutlinedButton.styleFrom(
              backgroundColor: const Color(0xFF1E241E),
              foregroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF1E241E)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            icon: const Icon(Icons.code_rounded, color: Colors.white, size: 21),
            label: const Text(
              'Continuar con GitHub',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: width,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                '¿No tienes cuenta?',
                style: TextStyle(color: Color(0xFF5F6B5E)),
              ),
              const SizedBox(width: 6),
              TextButton(
                onPressed: onSignUpTap,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF4E8F3E),
                ),
                child: const Text(
                  'Regístrate',
                  style: TextStyle(
                    color: Color(0xFF4E8F3E),
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline,
                    decorationColor: Color(0xFF4E8F3E),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Inicia sesión para ordenar tus platillos favoritos',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7268)),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
