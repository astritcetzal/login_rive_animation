import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart' hide Image;
import '../services/api_client.dart';
import '../services/cart_service.dart';
import '../services/session_service.dart';

typedef _TableOption = ({int id, String label});
typedef _PaymentOption = ({String code, String label});

class CartBottomSheet extends StatefulWidget {
  const CartBottomSheet({super.key});

  @override
  State<CartBottomSheet> createState() => _CartBottomSheetState();
}

class _CartBottomSheetState extends State<CartBottomSheet> {
  static const Color _bgCream = Color(0xFFFDFBF9);
  static const Color _espresso = Color(0xFF331B24);
  static const Color _titleDark = Color(0xFF1E1E1E);
  static const Color _mutedGray = Color(0xFF8E8E93);

  static const List<_PaymentOption> _paymentOptions = [
    (code: 'E', label: 'Efectivo'),
    (code: 'T', label: 'Tarjeta / Transferencia'),
  ];

  static final List<_TableOption> _fallbackTables = List.generate(
    6,
    (index) => (id: index + 1, label: 'Mesa ${index + 1}'),
  );

  List<_TableOption> _tables = _fallbackTables;
  int _selectedTableId = 1;
  String _selectedPaymentCode = _paymentOptions.first.code;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _loadTables();
  }

  Future<void> _loadTables() async {
    try {
      final rawTables = await ApiClient.getTables();
      final parsed = <_TableOption>[];

      for (final table in rawTables) {
        if (table is! Map) continue;
        final isAvailable = table['available'] ?? table['active'] ?? true;
        if (isAvailable == false) continue;

        final rawId = table['tableId'] ?? table['id'];
        final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
        if (id == null) continue;

        final rawNumber = table['number'] ?? table['name'] ?? table['tableNumber'];
        final label = (rawNumber != null && rawNumber.toString().trim().isNotEmpty)
            ? 'Mesa ${rawNumber.toString().trim()}'
            : 'Mesa $id';
        parsed.add((id: id, label: label));
      }

      if (!mounted || parsed.isEmpty) return;
      setState(() {
        _tables = parsed;
        _selectedTableId = parsed.first.id;
      });
    } catch (_) {
      // Mantiene el respaldo numérico 1..6 si el endpoint /tables no está disponible
    }
  }

  Future<void> _confirmOrder() async {
    final cart = CartService.instance;
    if (cart.isEmpty) return;

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final resolvedClientId = await ApiClient.resolveCurrentClientId();

      final payload = <String, dynamic>{
        'clientId': resolvedClientId,
        'tableId': _selectedTableId,
        'paymentMethod': _selectedPaymentCode,
        'details': cart.items
            .map(
              (item) => {
                'productId': item.productId,
                'quantity': item.quantity,
              },
            )
            .toList(),
      };

      final createdOrder = await ApiClient.createOrder(payload);
      if (createdOrder is Map) {
        final rawOrderId = createdOrder['orderId'] ??
            createdOrder['idOrder'] ??
            createdOrder['id'];
        final orderId = rawOrderId is int
            ? rawOrderId
            : int.tryParse(rawOrderId?.toString() ?? '');
        if (orderId != null) {
          SessionService.instance.registerUserOrder(
            FirebaseAuth.instance.currentUser?.uid,
            orderId,
          );
        }
      }
      cart.clear();
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = ApiClient.isNetworkError(e)
            ? 'Servidor no disponible. Verifica la conexión e inténtalo de nuevo.'
            : e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CartService.instance,
      builder: (context, _) {
        final cart = CartService.instance;
        final items = cart.items;

        return SafeArea(
          child: Container(
            color: _bgCream,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text(
                      'Mi Canasta',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _titleDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const SizedBox(
                      width: 44,
                      height: 44,
                      child: RiveAnimation.asset(
                        'assets/credit_card.riv',
                        artboard: 'Full Animation',
                        stateMachines: ['State Machine 1'],
                        fit: BoxFit.contain,
                      ),
                    ),
                    const Spacer(),
                    if (items.isNotEmpty)
                      TextButton(
                        onPressed: _isSubmitting ? null : cart.clear,
                        child: const Text(
                          'Vaciar',
                          style: TextStyle(color: Color(0xFFB42318)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.shopping_bag_outlined,
                          size: 48,
                          color: _mutedGray,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Tu canasta está vacía',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _mutedGray,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _CartItemTile(
                          item: item,
                          onIncrement: _isSubmitting
                              ? null
                              : () => cart.increment(item.productId),
                          onDecrement: _isSubmitting
                              ? null
                              : () => cart.decrement(item.productId),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          initialValue: _tables.any((t) => t.id == _selectedTableId)
                              ? _selectedTableId
                              : _tables.first.id,
                          decoration: const InputDecoration(
                            labelText: 'Mesa',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          items: _tables
                              .map(
                                (table) => DropdownMenuItem<int>(
                                  value: table.id,
                                  child: Text(
                                    table.label,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: _isSubmitting
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _selectedTableId = value);
                                  }
                                },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedPaymentCode,
                          decoration: const InputDecoration(
                            labelText: 'Pago',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          items: _paymentOptions
                              .map(
                                (option) => DropdownMenuItem<String>(
                                  value: option.code,
                                  child: Text(
                                    option.label,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: _isSubmitting
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _selectedPaymentCode = value);
                                  }
                                },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _SummaryRow(
                    label: 'Subtotal',
                    value: '\$${cart.subtotal.toStringAsFixed(2)}',
                  ),
                  const SizedBox(height: 4),
                  _SummaryRow(
                    label: 'Total',
                    value: '\$${cart.total.toStringAsFixed(2)}',
                    isTotal: true,
                  ),
                  if (_errorText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _errorText!,
                      style: const TextStyle(
                        color: Color(0xFFB42318),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _confirmOrder,
                    style: FilledButton.styleFrom(
                      backgroundColor: _espresso,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Confirmar Pedido',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
  });

  static const Color _espresso = Color(0xFF331B24);
  static const Color _titleDark = Color(0xFF1E1E1E);
  static const Color _mutedGray = Color(0xFF8E8E93);

  final CartItem item;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _espresso.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 48,
              height: 48,
              color: const Color(0xFFF3EFEA),
              child: Image.network(
                item.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.restaurant_menu_rounded,
                  size: 22,
                  color: _mutedGray,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _titleDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '\$${item.subtotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _espresso,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onDecrement,
                icon: const Icon(Icons.remove_circle_outline_rounded),
                color: _espresso,
                iconSize: 22,
                visualDensity: VisualDensity.compact,
              ),
              Text(
                '${item.quantity}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _titleDark,
                ),
              ),
              IconButton(
                onPressed: onIncrement,
                icon: const Icon(Icons.add_circle_outline_rounded),
                color: _espresso,
                iconSize: 22,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  final String label;
  final String value;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500,
            color: isTotal ? const Color(0xFF1E1E1E) : const Color(0xFF6E6E73),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 18 : 14,
            fontWeight: isTotal ? FontWeight.w800 : FontWeight.w700,
            color: const Color(0xFF331B24),
          ),
        ),
      ],
    );
  }
}
