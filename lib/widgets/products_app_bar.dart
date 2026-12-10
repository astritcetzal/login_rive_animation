import 'package:flutter/material.dart';
import '../services/cart_service.dart';

class ProductsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ProductsAppBar({
    super.key,
    required this.isAdmin,
    required this.onOpenCart,
    required this.onOpenPurchases,
    required this.onOpenProfile,
    required this.onLogout,
  });

  static const Color _bgCream = Color(0xFFF9FAF7);
  static const Color _green = Color(0xFF6BB359);
  static const Color _espresso = Color(0xFF1E241E);

  final bool isAdmin;
  final VoidCallback onOpenCart;
  final VoidCallback onOpenPurchases;
  final VoidCallback onOpenProfile;
  final VoidCallback onLogout;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: kToolbarHeight,
      backgroundColor: _bgCream,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      actions: [
        if (!isAdmin) ...[
          Center(
            child: ListenableBuilder(
              listenable: CartService.instance,
              builder: (context, _) {
                final count = CartService.instance.totalItems;
                return IconButton(
                  tooltip: 'Mi Canasta',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  onPressed: onOpenCart,
                  icon: Badge.count(
                    count: count,
                    isLabelVisible: count > 0,
                    backgroundColor: _green,
                    textColor: Colors.white,
                    child: const Icon(
                      Icons.shopping_bag_outlined,
                      size: 24,
                      color: _espresso,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
        ],
        _ActionButton(
          tooltip: isAdmin
              ? 'Todos los Pedidos / Reporte de Ventas'
              : 'Mis Pedidos',
          icon: isAdmin
              ? Icons.analytics_outlined
              : Icons.receipt_long_outlined,
          onPressed: onOpenPurchases,
        ),
        const SizedBox(width: 10),
        _ActionButton(
          tooltip: 'Perfil y configuración',
          icon: Icons.person_outline_rounded,
          onPressed: onOpenProfile,
        ),
        const SizedBox(width: 10),
        _ActionButton(
          tooltip: 'Cerrar sesión',
          icon: Icons.logout_rounded,
          onPressed: onLogout,
        ),
        const SizedBox(width: 16),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        icon: Icon(icon, size: 24, color: ProductsAppBar._espresso),
        onPressed: onPressed,
      ),
    );
  }
}
