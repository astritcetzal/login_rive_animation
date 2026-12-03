import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart' hide Image;
import '../services/api_client.dart';
import '../services/cart_service.dart';
import '../services/session_service.dart';
import '../services/supabase_auth_service.dart';

typedef _TableOption = ({
  int id,
  String tableNumber,
  String location,
  bool isActive,
});
typedef _PaymentOption = ({String code, String label});

class CartBottomSheet extends StatefulWidget {
  const CartBottomSheet({super.key});

  @override
  State<CartBottomSheet> createState() => _CartBottomSheetState();
}

class _CartBottomSheetState extends State<CartBottomSheet> {
  static const Color _bgCream = Color(0xFFF9FAF7);
  static const Color _green = Color(0xFF6BB359);
  static const Color _darkGreen = Color(0xFF4E8F3E);
  static const Color _espresso = Color(0xFF1E241E);
  static const Color _earthMuted = Color(0xFF5F6B5E);
  static const Color _sandBorder = Color(0xFFE5EAE2);

  static const List<_PaymentOption> _paymentOptions = [
    (code: 'E', label: 'Efectivo'),
    (code: 'T', label: 'Tarjeta / Transferencia'),
  ];

  static final List<_TableOption> _fallbackTables = List.generate(
    6,
    (index) => (
      id: index + 1,
      tableNumber: '${index + 1}',
      location: '',
      isActive: true,
    ),
  );

  List<_TableOption> _tables = _fallbackTables;
  int? _selectedTableId = 1;
  String _selectedPaymentCode = _paymentOptions.first.code;
  bool _isSubmitting = false;
  String? _errorText;

  bool get _hasAvailableTable => _tables.any((table) => table.isActive);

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
        final rawId = table['tableId'] ?? table['id'];
        final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
        if (id == null) continue;

        final isActive = (table['active'] ?? table['available']) == true;
        final tableNumber =
            (table['tableNumber'] ?? table['number'] ?? id).toString().trim();
        final location = (table['location'] ?? '').toString().trim();

        parsed.add((
          id: id,
          tableNumber: tableNumber,
          location: location,
          isActive: isActive,
        ));
      }

      if (!mounted || parsed.isEmpty) return;

      final firstFree = parsed.where((table) => table.isActive).firstOrNull;
      setState(() {
        _tables = parsed;
        _selectedTableId = firstFree?.id;
      });
    } catch (_) {
      // Mantiene el respaldo numérico 1..6 si el endpoint /tables no está disponible
    }
  }

  Future<void> _confirmOrder() async {
    final cart = CartService.instance;
    if (cart.isEmpty || _selectedTableId == null) return;

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      int? clientId = SessionService.instance.idCliente;
      if (clientId == null) {
        await SessionService.instance.syncCurrentUser();
        clientId = SessionService.instance.idCliente;
      }
      final resolvedClientId =
          clientId ?? await ApiClient.resolveCurrentClientId();
      final tableId = _selectedTableId!;

      final payload = <String, dynamic>{
        'clientId': resolvedClientId,
        'tableId': tableId,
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
      final orderMap = <String, dynamic>{
        if (createdOrder is Map) ...Map<String, dynamic>.from(createdOrder),
        'clientId': resolvedClientId,
        'tableId': tableId,
        'paymentMethod': _selectedPaymentCode,
        'total': double.parse(cart.total.toStringAsFixed(2)),
        'details': cart.items
            .map(
              (item) => {
                'productId': item.productId,
                'productName': item.name,
                'quantity': item.quantity,
                'unitPrice': item.price,
                'subtotal': double.parse(item.subtotal.toStringAsFixed(2)),
              },
            )
            .toList(),
      };
      SessionService.instance.addSessionOrder(
        FirebaseAuth.instance.currentUser?.uid ??
            SupabaseAuthService.instance.currentUserId,
        orderMap,
      );
      await ApiClient.setTableActive(tableId, false);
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
                        color: _espresso,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: const ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          _green,
                          BlendMode.hue,
                        ),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: RiveAnimation.asset(
                            'assets/credit_card.riv',
                            artboard: 'Full Animation',
                            stateMachines: ['State Machine 1'],
                            fit: BoxFit.contain,
                          ),
                        ),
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
                          color: _earthMuted,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Tu canasta está vacía',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _earthMuted,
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
                        child: DropdownButtonFormField<int?>(
                          isExpanded: true,
                          initialValue: _tables.any(
                            (t) => t.id == _selectedTableId && t.isActive,
                          )
                              ? _selectedTableId
                              : null,
                          hint: const Text(
                            'Sin mesas libres',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Mesa',
                            labelStyle: const TextStyle(color: _earthMuted),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: _sandBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: _sandBorder),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: _green,
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          items: _tables.map((table) {
                            final text = table.isActive
                                ? (table.location.isNotEmpty
                                    ? 'Mesa ${table.tableNumber} · ${table.location}'
                                    : 'Mesa ${table.tableNumber}')
                                : 'Mesa ${table.tableNumber} (Ocupada)';

                            return DropdownMenuItem<int?>(
                              value: table.id,
                              enabled: table.isActive,
                              child: Text(
                                text,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: TextStyle(
                                  color: table.isActive
                                      ? _espresso
                                      : _earthMuted,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (_isSubmitting || !_hasAvailableTable)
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
                          decoration: InputDecoration(
                            labelText: 'Pago',
                            labelStyle: const TextStyle(color: _earthMuted),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: _sandBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: _sandBorder),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: _green,
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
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
                  if (!_hasAvailableTable) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'Todas las mesas están ocupadas en este momento.',
                      style: TextStyle(
                        color: Color(0xFFE65100),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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
                    onPressed: (_isSubmitting || !_hasAvailableTable)
                        ? null
                        : _confirmOrder,
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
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

  static const Color _green = Color(0xFF6BB359);
  static const Color _darkGreen = Color(0xFF4E8F3E);
  static const Color _espresso = Color(0xFF1E241E);
  static const Color _earthMuted = Color(0xFF5F6B5E);
  static const Color _sandBorder = Color(0xFFE5EAE2);

  final CartItem item;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _sandBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 48,
              height: 48,
              color: const Color(0xFFE8F3E5),
              child: Image.network(
                item.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.restaurant_menu_rounded,
                  size: 22,
                  color: _earthMuted,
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
                    color: _espresso,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '\$${item.subtotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _darkGreen,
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
                color: _green,
                iconSize: 22,
                visualDensity: VisualDensity.compact,
              ),
              Text(
                '${item.quantity}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _espresso,
                ),
              ),
              IconButton(
                onPressed: onIncrement,
                icon: const Icon(Icons.add_circle_outline_rounded),
                color: _green,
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
            color: isTotal ? const Color(0xFF1E241E) : const Color(0xFF5F6B5E),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 18 : 14,
            fontWeight: isTotal ? FontWeight.w800 : FontWeight.w700,
            color: isTotal ? const Color(0xFF4E8F3E) : const Color(0xFF1E241E),
          ),
        ),
      ],
    );
  }
}
