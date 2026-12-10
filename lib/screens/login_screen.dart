import 'dart:async';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart';
import '../services/auth_service.dart';
import '../widgets/forgot_password_dialog.dart';
import '../widgets/login_credentials_form.dart';
import '../widgets/login_rive_header.dart';
import '../widgets/login_social_actions.dart';
import 'products_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.authService});

  final AuthServiceContract? authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _bgCream = Color(0xFFF9FAF7);

  late final AuthServiceContract _authService;
  bool _isObscure = true;
  bool _isLoading = false;
  String? _authError;

  StateMachineController? _controller;
  SMIBool? _isChecking;
  SMIBool? _isHandsUp;
  SMITrigger? _trigSuccess;
  SMITrigger? _trigFail;
  SMINumber? _numLook;
  Timer? _typingDebounce;

  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService.instance;
    _emailFocus.addListener(() {
      if (_emailFocus.hasFocus && _isHandsUp != null) {
        _isHandsUp?.change(false);
        _numLook?.value = 50.0;
      }
    });
    _passwordFocus.addListener(() => _isHandsUp?.change(_passwordFocus.hasFocus));
  }

  @override
  void dispose() {
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _typingDebounce?.cancel();
    super.dispose();
  }

  void _onRiveInit(Artboard artboard) {
    _controller =
        StateMachineController.fromArtboard(artboard, 'State Machine 1');
    if (_controller == null) return;
    artboard.addController(_controller!);
    _isChecking = _controller!.findSMI('isFocus');
    _isHandsUp = _controller!.findSMI('IsPassword');
    _trigSuccess = _controller!.findSMI('login_success');
    _trigFail = _controller!.findSMI('login_fail');
    _numLook = _controller!.findSMI('eye_track');
  }

  void _resetBearFocus() {
    FocusScope.of(context).unfocus();
    _typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);
    _numLook?.value = 50.0;
  }

  void _onEmailChanged(String value) {
    if (_isChecking == null) return;
    _isChecking!.change(true);
    _numLook?.value = (value.length / 80.0 * 100.0).clamp(0.0, 100.0);
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 3), () {
      if (mounted) _isChecking?.change(false);
    });
  }

  void _failAuth(
    String message, {
    bool inline = false,
    bool snackBar = false,
    int snackSeconds = 4,
  }) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (inline) _authError = message;
    });
    _trigFail?.fire();
    if (!snackBar) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: snackSeconds),
      ));
  }

  Future<void> _completeSuccess(Duration delay) async {
    if (!mounted) return;
    setState(() => _isLoading = false);
    _trigSuccess?.fire();
    await Future.delayed(delay);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const ProductsScreen()),
    );
  }

  Future<void> _onLogin() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    setState(() => _authError = null);
    _resetBearFocus();
    if (email.isEmpty || pass.isEmpty) {
      _failAuth(
        'Credenciales inválidas. Verifica tu correo y contraseña.',
        inline: true,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(seconds: 2));
      await _authService.signInWithEmailAndPassword(email: email, password: pass);
      await _completeSuccess(const Duration(seconds: 2));
    } on AuthFailureException catch (e) {
      _failAuth(e.message, inline: true);
    }
  }

  Future<void> _runSocialSignIn(
    Future<void> Function() action, {
    required Duration delay,
    required String fallbackError,
    bool inlineOnError = false,
    int snackSeconds = 4,
  }) async {
    setState(() {
      _authError = null;
      _isLoading = true;
    });
    _resetBearFocus();
    try {
      await action();
      await _completeSuccess(delay);
    } on AuthFailureException catch (e) {
      _failAuth(e.message, inline: inlineOnError, snackBar: true, snackSeconds: snackSeconds);
    } catch (e) {
      debugPrint('Error en autenticación social: $e');
      _failAuth(fallbackError, inline: inlineOnError, snackBar: true, snackSeconds: snackSeconds);
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final sent = await ForgotPasswordDialog.show(
      context,
      initialEmail: _emailCtrl.text.trim(),
      authService: _authService,
    );
    if (sent != true || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Te enviamos un enlace de recuperación. Revisa tu correo y la carpeta de spam.'),
      backgroundColor: Colors.green,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: _bgCream,
      body: SingleChildScrollView(
        child: Stack(
          children: [
            const LoginWaveBackground(),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    LoginRiveHeader(width: width, onRiveInit: _onRiveInit),
                    const SizedBox(height: 14),
                    LoginCredentialsForm(
                      width: width,
                      emailController: _emailCtrl,
                      passwordController: _passCtrl,
                      emailFocusNode: _emailFocus,
                      passwordFocusNode: _passwordFocus,
                      isObscure: _isObscure,
                      isLoading: _isLoading,
                      authError: _authError,
                      onEmailChanged: _onEmailChanged,
                      onPasswordChanged: (_) => _isHandsUp?.change(true),
                      onToggleObscure: () => setState(() => _isObscure = !_isObscure),
                      onForgotPassword: _showForgotPasswordDialog,
                      onLogin: _onLogin,
                    ),
                    const SizedBox(height: 16),
                    LoginSocialActions(
                      width: width,
                      isLoading: _isLoading,
                      onGoogleSignIn: () => _runSocialSignIn(
                        _authService.signInWithGoogle,
                        delay: const Duration(seconds: 2),
                        fallbackError: 'No se pudo iniciar sesión con Google. Intenta de nuevo.',
                      ),
                      onGitHubSignIn: () => _runSocialSignIn(
                        _authService.signInWithGitHub,
                        delay: const Duration(seconds: 1),
                        fallbackError: 'No se pudo iniciar sesión con GitHub. Intenta de nuevo.',
                        inlineOnError: true,
                        snackSeconds: 6,
                      ),
                      onSignUpTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SignUpScreen()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
