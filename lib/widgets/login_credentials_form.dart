import 'package:flutter/material.dart';

class LoginCredentialsForm extends StatelessWidget {
  const LoginCredentialsForm({
    super.key,
    required this.width,
    required this.emailController,
    required this.passwordController,
    required this.emailFocusNode,
    required this.passwordFocusNode,
    required this.isObscure,
    required this.isLoading,
    required this.authError,
    required this.onEmailChanged,
    required this.onPasswordChanged,
    required this.onToggleObscure,
    required this.onForgotPassword,
    required this.onLogin,
  });

  static const Color _green = Color(0xFF6BB359);
  static const Color _darkGreen = Color(0xFF4E8F3E);
  static const Color _espresso = Color(0xFF1E241E);
  static const Color _earthMuted = Color(0xFF5F6B5E);
  static const Color _sandBorder = Color(0xFFE5EAE2);

  final double width;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final FocusNode emailFocusNode;
  final FocusNode passwordFocusNode;
  final bool isObscure;
  final bool isLoading;
  final String? authError;
  final ValueChanged<String> onEmailChanged;
  final ValueChanged<String> onPasswordChanged;
  final VoidCallback onToggleObscure;
  final VoidCallback onForgotPassword;
  final VoidCallback onLogin;

  InputDecoration _fieldDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
      borderSide: BorderSide(color: _sandBorder),
    );
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: _earthMuted),
      prefixIcon: Icon(prefixIcon, color: _earthMuted),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      border: border,
      enabledBorder: border,
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide(color: _green, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: emailController,
          focusNode: emailFocusNode,
          style: const TextStyle(color: _espresso),
          onChanged: onEmailChanged,
          decoration: _fieldDecoration(
            hintText: 'Correo electrónico',
            prefixIcon: Icons.email,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: passwordController,
          focusNode: passwordFocusNode,
          style: const TextStyle(color: _espresso),
          onChanged: onPasswordChanged,
          obscureText: isObscure,
          decoration: _fieldDecoration(
            hintText: 'Contraseña',
            prefixIcon: Icons.lock,
            suffixIcon: IconButton(
              onPressed: onToggleObscure,
              icon: Icon(
                isObscure ? Icons.visibility : Icons.visibility_off,
                color: _earthMuted,
              ),
            ),
          ),
        ),
        if (authError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                authError!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: isLoading ? null : onForgotPassword,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: _darkGreen,
            ),
            child: const Text(
              '¿Olvidaste tu contraseña?',
              style: TextStyle(
                color: _darkGreen,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
                decorationColor: _darkGreen,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: width,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _green.withValues(alpha: 0.6),
              elevation: 3,
              shadowColor: _darkGreen.withValues(alpha: 0.25),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            onPressed: isLoading ? null : onLogin,
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Iniciar sesión',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
