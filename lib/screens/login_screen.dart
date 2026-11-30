import 'package:flutter/material.dart';
import '../services/api_client.dart';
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

    // 2) Login en el backend del restaurante con las credenciales configuradas
    // Si Spring Boot no responde, permitimos entrar con rol por defecto
    try {
      await ApiClient.loginWithEnvCredentials();
    } catch (e) {
      debugPrint('Spring Boot no disponible tras login de Firebase: $e');
    } finally {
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
      } catch (e) {
        debugPrint('Spring Boot no disponible tras Google Sign-In: $e');
      } finally {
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
                Navigator.pop(dialogContext);
                showResetEmailSent();
              } on FirebaseAuthException catch (e) {
                // user-not-found se trata como éxito para evitar enumeración
                if (e.code == 'user-not-found') {
                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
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
              title: const Text('Recuperar contraseña'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Escribe tu correo y te enviaremos un enlace para '
                    'restablecer tu contraseña.',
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
                      prefixIcon: const Icon(Icons.email),
                      errorText: error,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: sending ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: sending ? null : sendReset,
                  child: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Enviar'),
                ),
              ],
            );
          },
        );
      },
    );

    resetCtrl.dispose();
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
      body: SingleChildScrollView(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 12),
                const Text(
                  'Cocina Mexicana',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2B1B1E),
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: screenSize.width,
                  height: 200,
                  child: RiveAnimation.asset(
                    'assets/login-bear-animation.riv',
                    stateMachines: ['Login Machine'],
                    //1.2 Vincular la animación
                    onInit: (artboard) {
                      _controller = StateMachineController.fromArtboard(
                        artboard,
                        'Login Machine',
                      );
                      //1.3 Verificar que inició bien
                      if (_controller == null) return;
                      //Agregar el controlador al escenario
                      artboard.addController(_controller!);
                      //1.4 Vincular las variabnles
                      _isChecking = _controller!.findSMI('isChecking');
                      _isHandsUp = _controller!.findSMI('isHandsUp');
                      _trigSuccess = _controller!.findSMI('trigSuccess');
                      _trigFail = _controller!.findSMI('trigFail');
                      _numLook = _controller!.findSMI('numLook');
                    },
                  ),
                ),
                //para separar elementos
                SizedBox(height: 10),
                //email
                TextField(
                  //4.8 Vinvular el controller
                  controller: emailCtrl,
                  //2.3 Asignar el focus al textfield
                  focusNode: _emailFocus,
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
                    prefixIcon: const Icon(Icons.email),
                    border: OutlineInputBorder(
                      //propiedas para redondear los bordes
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // contraseña
                TextField(
                  //4.8 Vinvular el controller
                  controller: passCtrl,
                  //2.3 Asignar el focus al textfield
                  focusNode: _passwordFocus,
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
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      onPressed: () {
                        //Refrescar el icono
                        setState(() {
                          _isObscure = !_isObscure;
                        });
                      },
                      icon: Icon(
                        _isObscure ? Icons.visibility : Icons.visibility_off,
                      ),
                    ),
                    border: OutlineInputBorder(
                      //propiedas para redondear los bordes
                      borderRadius: BorderRadius.circular(12),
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
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    child: const Text(
                      "¿Olvidaste tu contraseña?",
                      style: TextStyle(decoration: TextDecoration.underline),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: screenSize.width,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3A1D24),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          const Color(0xFF3A1D24).withValues(alpha: 0.6),
                      elevation: 4,
                      shadowColor:
                          const Color(0xFF3A1D24).withValues(alpha: 0.35),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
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
                const SizedBox(height: 12),
                SizedBox(
                  width: screenSize.width,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _onGoogleSignIn,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFFFFF),
                      foregroundColor: const Color(0xFF2B1B1E),
                      side: const BorderSide(
                        color: Color(0xFFD6CCC8),
                        width: 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const GoogleLogo(size: 20),
                    label: const Text(
                      "Continuar con Google",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2B1B1E),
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
                      const Text("¿No tienes cuenta?"),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_)=> const SignUpScreen()),
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF8C2D38),
                        ),
                        child: const Text(
                          "Regístrate",
                          style: TextStyle(
                            color: Color(0xFF8C2D38),
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline,
                            decorationColor: Color(0xFF8C2D38),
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