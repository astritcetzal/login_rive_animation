import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

class LoginWaveBackground extends StatelessWidget {
  const LoginWaveBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipPath(
        clipper: _TopOrganicWaveClipper(),
        child: Container(
          height: 192,
          decoration: const BoxDecoration(color: Color(0xFFEAF3E8)),
        ),
      ),
    );
  }
}

class LoginRiveHeader extends StatelessWidget {
  const LoginRiveHeader({
    super.key,
    required this.width,
    required this.onRiveInit,
  });

  final double width;
  final OnInitCallback onRiveInit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 280,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: width,
              height: 250,
              child: RiveAnimation.asset(
                'assets/login-ver2.riv',
                stateMachines: const ['State Machine 1'],
                onInit: onRiveInit,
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
    );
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
