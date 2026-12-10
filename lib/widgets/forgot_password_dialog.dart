import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class ForgotPasswordDialog extends StatefulWidget {
  const ForgotPasswordDialog({
    super.key,
    required this.initialEmail,
    this.authService,
  });

  final String initialEmail;
  final AuthServiceContract? authService;

  static Future<bool?> show(
    BuildContext context, {
    required String initialEmail,
    AuthServiceContract? authService,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ForgotPasswordDialog(
        initialEmail: initialEmail,
        authService: authService,
      ),
    );
  }

  @override
  State<ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<ForgotPasswordDialog> {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  late final TextEditingController _resetCtrl;
  late final AuthServiceContract _authService;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _resetCtrl = TextEditingController(text: widget.initialEmail);
    _authService = widget.authService ?? AuthService.instance;
  }

  @override
  void dispose() {
    _resetCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    final email = _resetCtrl.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Ingresa tu correo.');
      return;
    }
    if (!_emailRegex.hasMatch(email)) {
      setState(() => _error = 'El correo no tiene un formato válido.');
      return;
    }

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      await _authService.sendPasswordResetEmail(email);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AuthFailureException catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = 'No pudimos conectar con Firebase. Intenta de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFF9FAF7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Text(
        'Recuperar contraseña',
        style: TextStyle(
          color: Color(0xFF1E241E),
          fontWeight: FontWeight.w800,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Escribe tu correo y te enviaremos un enlace para '
            'restablecer tu contraseña.',
            style: TextStyle(color: Color(0xFF5F6B5E)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _resetCtrl,
            enabled: !_sending,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            onSubmitted: (_) {
              if (!_sending) _sendReset();
            },
            decoration: InputDecoration(
              hintText: 'Correo electrónico',
              hintStyle: const TextStyle(color: Color(0xFF5F6B5E)),
              prefixIcon: const Icon(Icons.email, color: Color(0xFF5F6B5E)),
              filled: true,
              fillColor: const Color(0xFFFFFFFF),
              errorText: _error,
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
                borderSide: const BorderSide(
                  color: Color(0xFF6BB359),
                  width: 1.6,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF5F6B5E),
          ),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _sending ? null : _sendReset,
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF4E8F3E),
          ),
          child: _sending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF6BB359),
                  ),
                )
              : const Text(
                  'Enviar',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
        ),
      ],
    );
  }
}
