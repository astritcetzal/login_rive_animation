import 'package:flutter/material.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.isAdmin,
    required this.onTap,
    required this.onAddToCart,
    this.onEdit,
    this.onDelete,
  });

  static const Color _green = Color(0xFF6BB359);
  static const Color _darkGreen = Color(0xFF4E8F3E);
  static const Color _earthMuted = Color(0xFF5F6B5E);
  static const Color _espresso = Color(0xFF1E241E);
  static const Color _sandBorder = Color(0xFFE5EAE2);

  final dynamic product;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  String _productName() {
    final rawName = product['name']?.toString().trim();
    return (rawName != null && rawName.isNotEmpty) ? rawName : 'Sin nombre';
  }

  String _categoryName() {
    final category = product['category'];
    if (category is Map) {
      final rawName = category['category'] ??
          category['descripcion'] ??
          category['description'];
      if (rawName != null && rawName.toString().trim().isNotEmpty) {
        return rawName.toString().trim();
      }
    }
    if (product['categoryId'] != null) {
      return 'Categoría #${product['categoryId']}';
    }
    return 'Sin categoría';
  }

  bool _isAvailable() {
    final raw = product['available'] ?? product['disponible'];
    if (raw is bool) return raw;
    if (raw != null) return raw.toString().toLowerCase() == 'true';
    return false;
  }

  String _formatPrice() {
    final rawPrice = product['price'];
    if (rawPrice is num) {
      return '\$${rawPrice.toStringAsFixed(2)}';
    }
    final parsed = num.tryParse(rawPrice?.toString() ?? '');
    if (parsed != null) {
      return '\$${parsed.toStringAsFixed(2)}';
    }
    return '\$${rawPrice ?? '0.00'}';
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = product['imageUrl']?.toString() ?? '';
    final name = _productName();
    final category = _categoryName();
    final price = _formatPrice();
    final isAvailable = _isAvailable();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _sandBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  Container(
                    height: 120,
                    width: double.infinity,
                    color: const Color(0xFFE8F3E5),
                    child: Image.network(
                      imageUrl,
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => const Icon(
                        Icons.image_not_supported,
                        size: 36,
                        color: _earthMuted,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: ProductAvailabilityBadge(isAvailable: isAvailable),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _espresso,
                          height: 1.18,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: _earthMuted,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          if (isAdmin) ...[
                            IconButton(
                              tooltip: 'Editar',
                              onPressed: onEdit,
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 18,
                                color: _darkGreen,
                              ),
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.all(6),
                              visualDensity: VisualDensity.compact,
                            ),
                            IconButton(
                              tooltip: 'Eliminar',
                              onPressed: onDelete,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: Color(0xFFB42318),
                              ),
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.all(6),
                              visualDensity: VisualDensity.compact,
                            ),
                          ] else
                            FilledButton.icon(
                              onPressed: isAvailable ? onAddToCart : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: _green,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    const Color(0xFFFFF4E0),
                                disabledForegroundColor:
                                    const Color(0xFFD98A1A),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                shape: const StadiumBorder(),
                                textStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              icon: Icon(
                                isAvailable
                                    ? Icons.add_rounded
                                    : Icons.block_rounded,
                                size: 15,
                              ),
                              label: Text(isAvailable ? 'Agregar' : 'Agotado'),
                            ),
                          const Spacer(),
                          Text(
                            price,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _darkGreen,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProductAvailabilityBadge extends StatelessWidget {
  const ProductAvailabilityBadge({super.key, required this.isAvailable});

  final bool isAvailable;

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isAvailable ? const Color(0xFFE8F3E5) : const Color(0xFFFFF4E0);
    final textColor =
        isAvailable ? const Color(0xFF4E8F3E) : const Color(0xFFD98A1A);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        isAvailable ? 'Disponible' : 'Agotado',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
