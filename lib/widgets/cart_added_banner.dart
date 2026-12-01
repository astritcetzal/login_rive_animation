import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

OverlayEntry? _activeTopBannerEntry;

void showCartAddedNotification(BuildContext context, String productName) {
  showTopBannerNotification(
    context,
    message: 'Se agregó "$productName" a tu canasta',
  );
}

void showTopBannerNotification(
  BuildContext context, {
  required String message,
  Color backgroundColor = const Color(0xFFF6FBF4),
  Color borderColor = const Color(0xFF6BB359),
  Color textColor = const Color(0xFF1E241E),
  String? lottieAsset = 'assets/Food.json',
  IconData? icon,
  Duration duration = const Duration(milliseconds: 1800),
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _removeActiveEntry();

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) => _TopBannerNotification(
      message: message,
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      textColor: textColor,
      lottieAsset: lottieAsset,
      icon: icon,
      duration: duration,
      onDismissed: () {
        if (_activeTopBannerEntry == entry) {
          _activeTopBannerEntry = null;
        }
        if (entry.mounted) {
          entry.remove();
        }
      },
    ),
  );

  _activeTopBannerEntry = entry;
  overlay.insert(entry);
}

void _removeActiveEntry() {
  final existing = _activeTopBannerEntry;
  _activeTopBannerEntry = null;
  if (existing != null && existing.mounted) {
    existing.remove();
  }
}

class _TopBannerNotification extends StatefulWidget {
  const _TopBannerNotification({
    required this.message,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.lottieAsset,
    required this.icon,
    required this.duration,
    required this.onDismissed,
  });

  final String message;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final String? lottieAsset;
  final IconData? icon;
  final Duration duration;
  final VoidCallback onDismissed;

  @override
  State<_TopBannerNotification> createState() => _TopBannerNotificationState();
}

class _TopBannerNotificationState extends State<_TopBannerNotification>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _controller.forward();
    _dismissTimer = Timer(widget.duration, () {
      if (mounted) {
        widget.onDismissed();
      }
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Widget? _buildLeading() {
    final asset = widget.lottieAsset;
    if (asset != null && asset.isNotEmpty) {
      return Lottie.asset(
        asset,
        width: 48,
        height: 48,
        repeat: false,
      );
    }
    if (widget.icon != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Icon(
          widget.icon,
          size: 30,
          color: widget.borderColor,
        ),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top + 12;
    final leading = _buildLeading();

    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, topPadding, 16, 0),
          child: SlideTransition(
            position: _slideAnimation,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Material(
                color: Colors.transparent,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: widget.backgroundColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: widget.borderColor.withValues(alpha: 0.45),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.10),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        if (leading != null) ...[
                          leading,
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            widget.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: widget.textColor,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
