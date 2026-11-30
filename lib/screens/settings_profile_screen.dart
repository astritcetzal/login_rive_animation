import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/api_client.dart';
import '../services/session_service.dart';
import 'login_screen.dart';

class SettingsProfileScreen extends StatefulWidget {
  const SettingsProfileScreen({super.key});

  @override
  State<SettingsProfileScreen> createState() => _SettingsProfileScreenState();
}

class _SettingsProfileScreenState extends State<SettingsProfileScreen> {
  static const Color _bgCream = Color(0xFFFDFBF9);
  static const Color _espresso = Color(0xFF331B24);
  static const Color _titleDark = Color(0xFF1E1E1E);

  bool _isSigningOut = false;

  Future<void> _signOut() async {
    setState(() {
      _isSigningOut = true;
    });

    ApiClient.logout();
    await FirebaseAuth.instance.signOut();
    try {
      await GoogleSignIn().signOut();
    } catch (_) {
      // Ignorar si no hubo sesión activa con Google
    }

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  String _formatCreationDate(DateTime? date) {
    if (date == null) return 'No disponible';
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  String _initialsFrom(String nameOrEmail) {
    final trimmed = nameOrEmail.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!.trim()
        : (user?.email ?? 'Usuario');
    final email = user?.email ?? 'Sin correo electrónico';
    final uid = user?.uid ?? 'No disponible';
    final photoUrl = user?.photoURL;
    final createdAt = _formatCreationDate(user?.metadata.creationTime);

    return Scaffold(
      backgroundColor: _bgCream,
      appBar: AppBar(
        backgroundColor: _bgCream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: _espresso,
        title: const Text(
          'Configuración y Perfil',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _titleDark,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProfileBadgeCard(
                  displayName: displayName,
                  email: email,
                  uid: uid,
                  createdAt: createdAt,
                  photoUrl: photoUrl,
                  initials: _initialsFrom(displayName),
                  isAdmin: SessionService.instance.isAdmin,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _isSigningOut ? null : _signOut,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF3A1D24),
                      foregroundColor: Colors.white,
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _isSigningOut
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.logout_rounded),
                    label: Text(
                      _isSigningOut ? 'Cerrando sesión...' : 'Cerrar sesión',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileBadgeCard extends StatelessWidget {
  const _ProfileBadgeCard({
    required this.displayName,
    required this.email,
    required this.uid,
    required this.createdAt,
    required this.photoUrl,
    required this.initials,
    required this.isAdmin,
  });

  static const Color _espresso = Color(0xFF3A1D24);
  static const Color _titleDark = Color(0xFF1E1E1E);

  final String displayName;
  final String email;
  final String uid;
  final String createdAt;
  final String? photoUrl;
  final String initials;
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFFF6E7EB),
                  Color(0xFFEAF2F8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3.5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 42,
                    backgroundColor: _espresso,
                    foregroundImage: hasPhoto ? NetworkImage(photoUrl!) : null,
                    onForegroundImageError: hasPhoto ? (_, __) {} : null,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  displayName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _titleDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _espresso.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isAdmin
                        ? _espresso
                        : Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _espresso.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Text(
                    isAdmin ? 'Administrador' : 'Cliente',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isAdmin ? Colors.white : _espresso,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _BadgeDetailRow(
                  icon: Icons.email_outlined,
                  label: 'Correo electrónico',
                  value: email,
                ),
                const SizedBox(height: 10),
                _BadgeDetailRow(
                  icon: Icons.fingerprint_rounded,
                  label: 'UID de Firebase',
                  value: uid,
                  selectable: true,
                ),
                const SizedBox(height: 10),
                _BadgeDetailRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Cuenta creada',
                  value: createdAt,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeDetailRow extends StatelessWidget {
  const _BadgeDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.selectable = false,
  });

  static const Color _espresso = Color(0xFF3A1D24);
  static const Color _titleDark = Color(0xFF1E1E1E);
  static const Color _mutedGray = Color(0xFF8E8E93);

  final IconData icon;
  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDFBF9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _espresso.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF5E8EC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: _espresso),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _mutedGray,
                  ),
                ),
                const SizedBox(height: 2),
                selectable
                    ? SelectableText(
                        value,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _titleDark,
                        ),
                      )
                    : Text(
                        value,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _titleDark,
                        ),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
