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

  static const Color _espresso = Color(0xFF331B24);
  static const Color _mutedGray = Color(0xFF8E8E93);
  static const Color _titleDark = Color(0xFF1E1E1E);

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
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                    color: const Color(0xFFF3EFEA),
                    child: Image.network(
                      imageUrl,
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => const Icon(
                        Icons.image_not_supported,
                        size: 36,
                        color: _mutedGray,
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
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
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
                          color: _titleDark,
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
                          color: _mutedGray,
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
                                color: _espresso,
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
                                backgroundColor: _espresso,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    const Color(0xFFFFF3E0),
                                disabledForegroundColor:
                                    const Color(0xFFE65100),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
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
                              color: _espresso,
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
        isAvailable ? const Color(0xFFE7F6EC) : const Color(0xFFFFF3E0);
    final textColor =
        isAvailable ? const Color(0xFF1F7A3E) : const Color(0xFFE65100);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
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
