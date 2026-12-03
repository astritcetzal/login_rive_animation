import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/session_service.dart';
import 'package:rive/rive.dart';
import 'dart:async'; //3.1 Importar el Timer
//5.1 Importar Firebase Auth y la pantalla de productos
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../widgets/google_logo.dart';
import 'products_screen.dart';
import 'signup_screen.dart';
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  //control para mostrar o ocultar contraseña
  bool _isObscure = true;

  //1.1 Máquina estados / o Cerebro de la animación
  StateMachineController? _controller; //seguridad nulo - Nullsafety // permitir que sea nulo para que no falle
  //StateMachineInput
  SMIBool? _isChecking;
  SMIBool? _isHandsUp;
  SMITrigger? _trigSuccess;
  SMITrigger? _trigFail;
  SMINumber? _numLook;

  //3.2 timer para detener el recorrido de la mirada
  Timer? _typingDebounce;

  //2.1 Creat variables para FocusNode
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  //4.1 - controllers para manipular lo que escribe el usuario
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  //4.2 Errores para mostrar en la UI (eliminados por regla OWASP: sin errores por campo en Login)
  //5.9 Error de credenciales: solo se muestra como texto rojo global, sin marcar campos
  String? authError;

  //5.2 Variable para mostrar el CircularProgressIndicador mientras carga
  bool _isLoading = false;

  // 4.3 Validadores (en Login solo verificamos que no estén vacíos según OWASP)

  //4.4 Dar acción al botón
  //5.3 Convertir _onLogin en asíncrono (Future<void> ... async)
  Future<void> _onLogin() async {
    final email = emailCtrl.text.trim();
    final pass = passCtrl.text;

    setState(() {
      authError = null;
    });

    FocusScope.of(context).unfocus();
    _typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);
    _numLook?.value = 50.0;

    // Validar únicamente que los campos no estén vacíos (OWASP)
    if (email.isEmpty || pass.isEmpty) {
      setState(() {
        authError = 'Credenciales inválidas. Verifica tu correo y contraseña.';
      });
      _trigFail?.fire();
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // 1) Login en Firebase (correo + contraseña)
    try {
      await Future.delayed(const Duration(seconds: 2));
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: pass,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        authError = 'Credenciales inválidas. Verifica tu correo y contraseña.';
      });
      _trigFail?.fire();
      return;
    }

    // 2) Login en el backend del restaurante y sincronización de perfil/rol
    // Si Spring Boot no responde, permitimos entrar con rol por defecto
    try {
      await ApiClient.loginWithEnvCredentials();
      await SessionService.instance.syncCurrentUser();
    } catch (e) {
      debugPrint('Spring Boot no disponible tras login de Firebase: $e');
      ApiClient.assignDefaultRole(email);
    }

    // 3) Todo bien: éxito del osito y navegación a Productos
    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });
    _trigSuccess?.fire();
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const ProductsScreen()),
    );
  }

  Future<void> _onGoogleSignIn() async {
    setState(() {
      authError = null;
      _isLoading = true;
    });

    FocusScope.of(context).unfocus();
    _typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);
    _numLook?.value = 50.0;

    void showGoogleError(String message) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }

    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
        });
        _trigFail?.fire();
        showGoogleError('Inicio de sesión con Google cancelado.');
        return;
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);

      try {
        await ApiClient.loginWithEnvCredentials();
        await SessionService.instance.syncCurrentUser();
      } catch (e) {
        debugPrint('Spring Boot no disponible tras Google Sign-In: $e');
        ApiClient.assignDefaultRole(googleUser.email);
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } catch (e) {
      debugPrint('Error en Google Sign-In: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _trigFail?.fire();
      showGoogleError('No se pudo iniciar sesión con Google. Intenta de nuevo.');
    }
  }

  Future<void> _onGitHubSignIn() async {
    setState(() {
      authError = null;
      _isLoading = true;
    });

    FocusScope.of(context).unfocus();
    _typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);
    _numLook?.value = 50.0;

    void showGitHubError(String message) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        authError = message;
      });
      _trigFail?.fire();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 6),
          ),
        );
    }

    try {
      final githubProvider = GithubAuthProvider()..addScope('user:email');
      final userCredential = kIsWeb
          ? await FirebaseAuth.instance.signInWithPopup(githubProvider)
          : await FirebaseAuth.instance.signInWithProvider(githubProvider);

      final email = userCredential.user?.email;

      try {
        await ApiClient.loginWithEnvCredentials();
        await SessionService.instance.syncCurrentUser();
      } catch (e) {
        debugPrint('Spring Boot no disponible tras GitHub Sign-In: $e');
        ApiClient.assignDefaultRole(email);
      }

      if (!mounted) return;
      setState(() => _isLoading = false);
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 1));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } on FirebaseAuthException catch (e) {
      debugPrint('Error en GitHub Sign-In (${e.code}): ${e.message}');
      final String message;
      if (e.code == 'canceled' || e.code == 'web-context-canceled') {
        message = 'Inicio de sesión con GitHub cancelado.';
      } else if (e.code == 'account-exists-with-different-credential') {
        message =
            'Ya existe una cuenta con ese correo usando otro método (Google o contraseña).';
      } else {
        message =
            'Error con GitHub (${e.code}): ${e.message ?? 'Intenta de nuevo.'}';
      }
      showGitHubError(message);
    } catch (e) {
      debugPrint('Error en GitHub Sign-In: $e');
      showGitHubError('No se pudo iniciar sesión con GitHub. Intenta de nuevo.');
    }
  }

  //6.1 Recuperación de contraseña: envía un correo real con Firebase
  Future<void> _showForgotPasswordDialog() async {
    // Precargamos el correo que el usuario ya escribió en el Login
    final resetCtrl = TextEditingController(text: emailCtrl.text.trim());
    bool sending = false;
    String? error;

    // Mensaje genérico (OWASP): no revelamos si el correo está registrado
    void showResetEmailSent() {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Te enviamos un enlace de recuperación. Revisa tu correo y la carpeta de spam.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> sendReset() async {
              final email = resetCtrl.text.trim();

              // Validación mínima: campo no vacío y formato de correo
              if (email.isEmpty) {
                setDialogState(() => error = 'Ingresa tu correo.');
                return;
              }
              final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
              if (!emailRegex.hasMatch(email)) {
                setDialogState(
                  () => error = 'El correo no tiene un formato válido.',
                );
                return;
              }

              setDialogState(() {
                sending = true;
                error = null;
              });

              try {
                await FirebaseAuth.instance.sendPasswordResetEmail(
                  email: email,
                );
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                showResetEmailSent();
              } on FirebaseAuthException catch (e) {
                // user-not-found se trata como éxito para evitar enumeración
                if (e.code == 'user-not-found') {
                  if (!dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop();
                  showResetEmailSent();
                  return;
                }
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  sending = false;
                  if (e.code == 'invalid-email') {
                    error = 'El correo no tiene un formato válido.';
                  } else if (e.code == 'too-many-requests') {
                    error = 'Demasiados intentos. Espera unos minutos.';
                  } else {
                    error = 'No pudimos enviar el enlace: ${e.message ?? e.code}';
                  }
                });
              } catch (_) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  sending = false;
                  error = 'No pudimos conectar con Firebase. Intenta de nuevo.';
                });
              }
            }

            return AlertDialog(
              backgroundColor: const Color(0xFFF9FAF7),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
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
                    controller: resetCtrl,
                    enabled: !sending,
                    autofocus: true,
                    keyboardType: TextInputType.emailAddress,
                    onSubmitted: (_) {
                      if (!sending) sendReset();
                    },
                    decoration: InputDecoration(
                      hintText: 'Correo electrónico',
                      hintStyle: const TextStyle(color: Color(0xFF5F6B5E)),
                      prefixIcon: const Icon(
                        Icons.email,
                        color: Color(0xFF5F6B5E),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFFFFFFF),
                      errorText: error,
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
                  onPressed: sending
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF5F6B5E),
                  ),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: sending ? null : sendReset,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF4E8F3E),
                  ),
                  child: sending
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
          },
        );
      },
    );
  }

  //----
  //2.2 crear los oyentes (listeners)
  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(() {
      if (_emailFocus.hasFocus) {
        if (_isHandsUp != null) {
          _isHandsUp?.change(false);
          //3.3 Mirada neutral
          _numLook?.value = 50.0;
        }
      }
    });
    _passwordFocus.addListener(() {
      //Manos arriba en password
      _isHandsUp?.change(_passwordFocus.hasFocus);
    });
  }
  //error: > BottomOverFlowed = desbordamiento de

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size; //obtiene el tamaño de la pantalla

    return Scaffold( // nos ayuda a cuidar - safe area / rap significa envolver
      backgroundColor: const Color(0xFFF9FAF7),
      body: SingleChildScrollView(
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ClipPath(
                clipper: _TopOrganicWaveClipper(),
                child: Container(
                  height: 192,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEAF3E8),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    SizedBox(
                      width: screenSize.width,
                      height: 280,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: SizedBox(
                              width: screenSize.width,
                              height: 250,
                              child: RiveAnimation.asset(
                                'assets/login-ver2.riv',
                                stateMachines: ['State Machine 1'],
                                //1.2 Vincular la animación
                                onInit: (artboard) {
                                  _controller =
                                      StateMachineController.fromArtboard(
                                    artboard,
                                    'State Machine 1',
                                  );
                                  //1.3 Verificar que inició bien
                                  if (_controller == null) return;
                                  //Agregar el controlador al escenario
                                  artboard.addController(_controller!);
                                  //1.4 Vincular las variabnles
                                  _isChecking =
                                      _controller!.findSMI('isFocus');
                                  _isHandsUp =
                                      _controller!.findSMI('IsPassword');
                                  _trigSuccess =
                                      _controller!.findSMI('login_success');
                                  _trigFail =
                                      _controller!.findSMI('login_fail');
                                  _numLook =
                                      _controller!.findSMI('eye_track');
                                },
                              ),
                            ),
                          ),
                          const Positioned(
                            top: 16,
                            left: 0,
                            right: 0,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'SABOR TRADICIONAL',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.6,
                                    color: Color(0xFF3A7D44),
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Cocina Mexicana',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E241E),
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    //para separar elementos
                    const SizedBox(height: 14),
                    //email
                    TextField(
                      //4.8 Vinvular el controller
                      controller: emailCtrl,
                      //2.3 Asignar el focus al textfield
                      focusNode: _emailFocus,
                      style: const TextStyle(color: Color(0xFF1E241E)),
                      //1.5 Vincular a campo de texto
                      onChanged: (value) {
                        if (_isHandsUp != null) {
                          //No tapes los ojos al ver el email
                          //_isHandsUp!.change(false);
                        }
                        //Si isCheking es null
                        if (_isChecking == null) return;
                        //Activa el modo chismoso
                        _isChecking!.change(true);
                        //3.4 Implementar recorrido de mirada
                        //Ajuste de límites del 0 al 100
                        //80 medidad de calibración
                        final look = (value.length / 80.0 * 100.0).clamp(0.0, 100.0);
                        _numLook?.value = look;
                        //3.5 Debounce: si vuelve a teclear, reinicia el contador
                        _typingDebounce?.cancel();
                        //Crear nuevo timer
                        _typingDebounce = Timer(const Duration(seconds: 3), () {
                          //si se cierra la pantalla, termina la ejecución
                          if (!mounted) return;
                          //Mirada nuetra / digamos que pasan los 3 segundos
                          _isChecking?.change(false);
                        }); //(duracion, callback)
                      },
                      decoration: InputDecoration(
                        //4.9 Sin errorText individual en Login (OWASP)
                        hintText: "Correo electrónico",
                        hintStyle: const TextStyle(color: Color(0xFF5F6B5E)),
                        prefixIcon: const Icon(
                          Icons.email,
                          color: Color(0xFF5F6B5E),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFFFFFFF),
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
                    // contraseña
                    TextField(
                      //4.8 Vinvular el controller
                      controller: passCtrl,
                      //2.3 Asignar el focus al textfield
                      focusNode: _passwordFocus,
                      style: const TextStyle(color: Color(0xFF1E241E)),
                      //1.5 Vincular a campo de texto
                      onChanged: (value) {
                        if (_isChecking != null) {
                          //No actives el modo chismoso
                          //_isChecking!.change(false);
                        }
                        //Si handsup no es null
                        if (_isHandsUp == null) return;
                        //Tapa los ojos
                        _isHandsUp!.change(true);
                      },
                      obscureText: _isObscure,
                      decoration: InputDecoration(
                        //4.9 Sin errorText individual en Login (OWASP)
                        hintText: "Contraseña",
                        hintStyle: const TextStyle(color: Color(0xFF5F6B5E)),
                        prefixIcon: const Icon(
                          Icons.lock,
                          color: Color(0xFF5F6B5E),
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            //Refrescar el icono
                            setState(() {
                              _isObscure = !_isObscure;
                            });
                          },
                          icon: Icon(
                            _isObscure ? Icons.visibility : Icons.visibility_off,
                            color: const Color(0xFF5F6B5E),
                          ),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFFFFFFF),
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
                    //5.10 Mensaje de credenciales incorrectas (solo texto, sin marcar la casilla)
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
                    //6.2 Abrir el diálogo de recuperación de contraseña
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _isLoading ? null : _showForgotPasswordDialog,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          foregroundColor: const Color(0xFF4E8F3E),
                        ),
                        child: const Text(
                          "¿Olvidaste tu contraseña?",
                          style: TextStyle(
                            color: Color(0xFF4E8F3E),
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                            decorationColor: Color(0xFF4E8F3E),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: screenSize.width,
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
                        onPressed: _isLoading ? null : _onLogin,
                        //5.9 Mostrar CircularProgressIndicador si está cargando, o el texto Login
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
                                "Iniciar sesión",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: Color(0xFFE5EAE2),
                            thickness: 1,
                          ),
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
                          child: Divider(
                            color: Color(0xFFE5EAE2),
                            thickness: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: screenSize.width,
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _onGoogleSignIn,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFFFFF),
                          foregroundColor: const Color(0xFF1E241E),
                          side: const BorderSide(
                            color: Color(0xFFDCE3D9),
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        icon: const GoogleLogo(size: 20),
                        label: const Text(
                          "Continuar con Google",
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
                      width: screenSize.width,
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _onGitHubSignIn,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E241E),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF1E241E)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        icon: const Icon(
                          Icons.code_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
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
                      width: screenSize.width,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "¿No tienes cuenta?",
                            style: TextStyle(color: Color(0xFF5F6B5E)),
                          ),
                          const SizedBox(width: 6),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_)=> const SignUpScreen()),
                              );
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF4E8F3E),
                            ),
                            child: const Text(
                              "Regístrate",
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
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF6B7268),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    //2.4 Liberar memoria/recurso en los focusNode y TextEditingControllers
    _emailFocus.dispose();
    _passwordFocus.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    //3.5 Liberar timer
    _typingDebounce?.cancel();
    super.dispose();
  }
}

class _TopOrganicWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 24);
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height + 24,
      size.width,
      size.height - 24,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
