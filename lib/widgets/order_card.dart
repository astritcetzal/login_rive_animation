import 'package:flutter/material.dart';

class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.purchase,
    required this.total,
    required this.itemCount,
    required this.isAdmin,
    this.onReleaseTable,
  });

  static const Color _pastelIceBlue = Color(0xFFEAF2F8);
  static const Color _espresso = Color(0xFF331B24);
  static const Color _titleDark = Color(0xFF1E1E1E);

  final dynamic purchase;
  final double total;
  final int itemCount;
  final bool isAdmin;
  final VoidCallback? onReleaseTable;

  String _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? 'No especificado' : text;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _pastelIceBlue,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 20,
                  backgroundColor: _espresso,
                  child: Icon(
                    Icons.receipt_long_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Pedido #${purchase['orderId'] ?? 's/n'}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _titleDark,
                    ),
                  ),
                ),
                Text(
                  '\$${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _espresso,
                  ),
                ),
              ],
            ),
            Divider(
              height: 24,
              thickness: 1,
              color: _espresso.withValues(alpha: 0.08),
            ),
            Row(
              children: [
                Expanded(
                  child: _InfoTile(
                    icon: Icons.person_outline_rounded,
                    label: 'Cliente',
                    value: _text(purchase['clientId']),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _InfoTile(
                    icon: Icons.table_restaurant_outlined,
                    label: 'Mesa',
                    value: _text(purchase['tableId']),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _InfoTile(
                    icon: Icons.payments_outlined,
                    label: 'Método de pago',
                    value: _text(purchase['paymentMethod']),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _InfoTile(
                    icon: Icons.inventory_2_outlined,
                    label: 'Artículos',
                    value: itemCount.toString(),
                  ),
                ),
              ],
            ),
            if (purchase['details'] is List &&
                (purchase['details'] as List).isNotEmpty) ...[
              Divider(
                height: 22,
                thickness: 1,
                color: _espresso.withValues(alpha: 0.08),
              ),
              _OrderDetailsList(details: purchase['details'] as List),
            ],
            if (isAdmin && onReleaseTable != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: onReleaseTable,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _espresso,
                    side: BorderSide(color: _espresso.withValues(alpha: 0.25)),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: const Icon(Icons.table_bar_rounded, size: 15),
                  label: const Text('Liberar mesa'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderDetailsList extends StatelessWidget {
  const _OrderDetailsList({required this.details});

  static const Color _espresso = Color(0xFF331B24);
  static const Color _titleDark = Color(0xFF1E1E1E);

  final List<dynamic> details;

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < details.length; i++)
          if (details[i] is Map) ...[
            if (i > 0) const SizedBox(height: 6),
            _buildRow(details[i] as Map),
          ],
      ],
    );
  }

  Widget _buildRow(Map<dynamic, dynamic> detail) {
    final product = detail['product'];
    final productName = (product is Map ? product['name'] : null) ??
        detail['productName'] ??
        'Platillo #${detail['productId'] ?? ''}';
    final rawQuantity = detail['quantity'] ?? detail['cantidad'] ?? 1;
    final quantityInt = rawQuantity is int
        ? rawQuantity
        : (int.tryParse(rawQuantity.toString()) ?? 1);

    final directSubtotal = detail['subtotal'] ?? detail['total'];
    final parsedDirect =
        directSubtotal != null ? _toDouble(directSubtotal) : 0.0;
    final unitPrice = _toDouble(
      detail['unitPrice'] ??
          detail['price'] ??
          (product is Map ? product['price'] : null) ??
          0,
    );
    final subtotal =
        parsedDirect > 0 ? parsedDirect : (unitPrice * quantityInt);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '${quantityInt}x',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: _espresso,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            productName.toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _titleDark,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '\$${subtotal.toStringAsFixed(2)}',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _espresso,
          ),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  static const Color _espresso = Color(0xFF331B24);
  static const Color _titleDark = Color(0xFF1E1E1E);
  static const Color _mutedGray = Color(0xFF6E6E73);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            icon,
            size: 16,
            color: _espresso.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(width: 8),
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
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _titleDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
