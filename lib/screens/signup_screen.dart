import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  // Controladores privados para encapsular el estado de los campos
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  // Visibilidad de contraseñas
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  // Errores específicos por campo (permitido y requerido en Registro por OWASP)
  String? _emailError;
  String? _passError;
  String? _confirmPassError;

  // --- REGLAS DE VALIDACIÓN (Métodos puros con responsabilidad única) ---

  bool _isValidInstitutionalEmail(String email) {
    final regex = RegExp(r'^[a-zA-Z0-9._%+-]+@tecdesoftware\.edu\.mx$');
    return regex.hasMatch(email.trim());
  }

  bool get _hasMinLength => _passCtrl.text.length >= 8;
  bool get _hasUppercase => RegExp(r'[A-Z]').hasMatch(_passCtrl.text);
  bool get _hasLowercase => RegExp(r'[a-z]').hasMatch(_passCtrl.text);
  bool get _hasDigit => RegExp(r'\d').hasMatch(_passCtrl.text);
  bool get _hasSpecialChar => RegExp(r'[^A-Za-z0-9]').hasMatch(_passCtrl.text);

  bool get _isPasswordStrong =>
      _hasMinLength &&
      _hasUppercase &&
      _hasLowercase &&
      _hasDigit &&
      _hasSpecialChar;

  // --- FLUJO DE REGISTRO EN FIREBASE ---

  Future<void> _onRegister() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final confirmPass = _confirmPassCtrl.text;

    // 1. Validar cada campo individualmente
    String? emailErr;
    if (email.isEmpty) {
      emailErr = 'Ingresa tu correo institucional.';
    } else if (!_isValidInstitutionalEmail(email)) {
      emailErr = 'Debe terminar en @tecdesoftware.edu.mx';
    }

    String? passErr;
    if (pass.isEmpty) {
      passErr = 'Ingresa una contraseña.';
    } else if (!_isPasswordStrong) {
      passErr = 'La contraseña no cumple todas las reglas de seguridad.';
    }

    String? confirmErr;
    if (confirmPass.isEmpty) {
      confirmErr = 'Confirma tu contraseña.';
    } else if (pass != confirmPass) {
      confirmErr = 'Las contraseñas no coinciden.';
    }

    setState(() {
      _emailError = emailErr;
      _passError = passErr;
      _confirmPassError = confirmErr;
    });

    // Si algún campo tiene error, detenemos el envío
    if (emailErr != null || passErr != null || confirmErr != null) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    // 2. Crear cuenta en Firebase Authentication
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: pass,
      );

      // Cerramos la sesión automática de Firebase para que el usuario inicie
      // sesión formalmente desde el Login (y pase por el osito + JWT del backend)
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cuenta creada con éxito. Ahora inicia sesión.'),
          backgroundColor: Color(0xFF4E8F3E),
        ),
      );

      // Regresar a LoginScreen usando pop (porque entramos con push)
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (e.code == 'email-already-in-use') {
          _emailError = 'Este correo institucional ya está registrado.';
        } else if (e.code == 'weak-password') {
          _passError = 'Firebase rechazó la contraseña por ser muy débil.';
        } else {
          _emailError = 'Error al registrar: ${e.message ?? e.code}';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _emailError = 'Ocurrió un error inesperado al conectar con Firebase.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE8F3E5),
        foregroundColor: const Color(0xFF1E241E),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Crear cuenta',
          style: TextStyle(
            color: Color(0xFF1E241E),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipPath(
                clipper: _SignUpHeaderClipper(),
                child: Container(
                  width: double.infinity,
                  color: const Color(0xFFE8F3E5),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 34),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Registro Institucional',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E241E),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Usa tu correo @tecdesoftware.edu.mx para acceder al menú.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF5F6B5E),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Campo Correo Institucional
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Color(0xFF1E241E)),
                      decoration: InputDecoration(
                        labelText: 'Correo institucional',
                        labelStyle: const TextStyle(color: Color(0xFF5F6B5E)),
                        hintText: 'usuario@tecdesoftware.edu.mx',
                        hintStyle: const TextStyle(color: Color(0xFF5F6B5E)),
                        prefixIcon: const Icon(
                          Icons.school_outlined,
                          color: Color(0xFF5F6B5E),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFFFFFFF),
                        errorText: _emailError,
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
                    const SizedBox(height: 14),

                    // Campo Contraseña
                    TextField(
                      controller: _passCtrl,
                      obscureText: _obscurePass,
                      style: const TextStyle(color: Color(0xFF1E241E)),
                      onChanged: (_) => setState(() {}), // Actualiza checklist visual
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        labelStyle: const TextStyle(color: Color(0xFF5F6B5E)),
                        prefixIcon: const Icon(
                          Icons.lock_outline,
                          color: Color(0xFF5F6B5E),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFFFFFFF),
                        errorText: _passError,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePass ? Icons.visibility : Icons.visibility_off,
                            color: const Color(0xFF5F6B5E),
                          ),
                          onPressed: () {
                            setState(() => _obscurePass = !_obscurePass);
                          },
                        ),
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
                    const SizedBox(height: 12),

                    // Reglas visibles en pantalla (Requisito de rúbrica)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFFFF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE5EAE2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'La contraseña debe incluir:',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1E241E),
                            ),
                          ),
                          const SizedBox(height: 6),
                          _RuleItem(label: 'Mínimo 8 caracteres', met: _hasMinLength),
                          _RuleItem(label: 'Al menos una mayúscula (A-Z)', met: _hasUppercase),
                          _RuleItem(label: 'Al menos una minúscula (a-z)', met: _hasLowercase),
                          _RuleItem(label: 'Al menos un número (0-9)', met: _hasDigit),
                          _RuleItem(label: 'Al menos un símbolo (!@#\$...)', met: _hasSpecialChar),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Campo Confirmar Contraseña
                    TextField(
                      controller: _confirmPassCtrl,
                      obscureText: _obscureConfirm,
                      style: const TextStyle(color: Color(0xFF1E241E)),
                      decoration: InputDecoration(
                        labelText: 'Confirmar contraseña',
                        labelStyle: const TextStyle(color: Color(0xFF5F6B5E)),
                        prefixIcon: const Icon(
                          Icons.lock_reset_outlined,
                          color: Color(0xFF5F6B5E),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFFFFFFF),
                        errorText: _confirmPassError,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirm ? Icons.visibility : Icons.visibility_off,
                            color: const Color(0xFF5F6B5E),
                          ),
                          onPressed: () {
                            setState(() => _obscureConfirm = !_obscureConfirm);
                          },
                        ),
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
                    const SizedBox(height: 24),

                    // Botón Registrar
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6BB359),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              const Color(0xFF6BB359).withValues(alpha: 0.6),
                          elevation: 3,
                          shadowColor:
                              const Color(0xFF4E8F3E).withValues(alpha: 0.25),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        onPressed: _isLoading ? null : _onRegister,
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Registrarme',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }
}

// Widget auxiliar privado para dibujar cada regla de contraseña
class _RuleItem extends StatelessWidget {
  const _RuleItem({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final color = met ? const Color(0xFF4E8F3E) : const Color(0xFF5F6B5E);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            met ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: color),
          ),
        ],
      ),
    );
  }
}

class _SignUpHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 22);
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height + 10,
      size.width,
      size.height - 22,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}