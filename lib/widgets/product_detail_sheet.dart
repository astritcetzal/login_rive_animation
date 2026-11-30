import 'package:flutter/material.dart';
import 'product_card.dart';

class ProductDetailSheet extends StatelessWidget {
  const ProductDetailSheet({
    super.key,
    required this.imageUrl,
    required this.name,
    required this.category,
    required this.price,
    required this.isAvailable,
    required this.isAdmin,
    required this.onAddToCart,
    required this.onEdit,
  });

  static const Color _bgCream = Color(0xFFF9FAF7);
  static const Color _green = Color(0xFF6BB359);
  static const Color _darkGreen = Color(0xFF4E8F3E);
  static const Color _espresso = Color(0xFF1E241E);
  static const Color _earthMuted = Color(0xFF5F6B5E);
  static const Color _sandBorder = Color(0xFFE5EAE2);

  final String imageUrl;
  final String name;
  final String category;
  final String price;
  final bool isAvailable;
  final bool isAdmin;
  final VoidCallback onAddToCart;
  final VoidCallback onEdit;

  static Future<void> show(
    BuildContext context, {
    required String imageUrl,
    required String name,
    required String category,
    required String price,
    required bool isAvailable,
    required bool isAdmin,
    required VoidCallback onAddToCart,
    required VoidCallback onEdit,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => ProductDetailSheet(
        imageUrl: imageUrl,
        name: name,
        category: category,
        price: price,
        isAvailable: isAvailable,
        isAdmin: isAdmin,
        onAddToCart: () {
          Navigator.pop(sheetContext);
          onAddToCart();
        },
        onEdit: () {
          Navigator.pop(sheetContext);
          onEdit();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxImageHeight = MediaQuery.of(context).size.height * 0.45;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom + 20;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: _sandBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxImageHeight),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: double.infinity,
                  color: const Color(0xFFE8F3E5),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Icon(
                        Icons.image_not_supported,
                        size: 48,
                        color: _earthMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _espresso,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        category,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: _earthMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ProductAvailabilityBadge(isAvailable: isAvailable),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              price,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: _darkGreen,
              ),
            ),
            const SizedBox(height: 20),
            if (isAdmin)
              FilledButton.icon(
                onPressed: onEdit,
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                icon: const Icon(Icons.edit_outlined),
                label: const Text(
                  'Editar platillo',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              )
            else
              FilledButton(
                onPressed: isAvailable ? onAddToCart : null,
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFFFF4E0),
                  disabledForegroundColor: const Color(0xFFD98A1A),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: Text(
                  isAvailable ? '+ Agregar a mi canasta' : 'Agotado',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
