import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/session_service.dart';
import '../widgets/error_view.dart';

typedef _PurchasesData = ({
  List<dynamic> purchases,
  Map<String, dynamic>? salesReport,
});

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  static const Color _bgCream = Color(0xFFFDFBF9);
  static const Color _espresso = Color(0xFF331B24);
  static const Color _titleDark = Color(0xFF1E1E1E);

  late Future<_PurchasesData> _purchasesFuture;

  @override
  void initState() {
    super.initState();
    _purchasesFuture = _loadData();
  }

  Future<_PurchasesData> _loadData() async {
    final orders = await ApiClient.getOrders();

    if (SessionService.instance.isAdmin) {
      Map<String, dynamic>? report;
      try {
        report = await ApiClient.getSalesReport();
      } catch (_) {
        report = null;
      }
      return (purchases: orders, salesReport: report);
    }

    final allowedIds = SessionService.instance.orderIdsForUser(
      FirebaseAuth.instance.currentUser?.uid,
    );
    final userOrders = orders.where((order) {
      if (order is! Map) return false;
      final rawId = order['orderId'] ?? order['id'];
      final orderId =
          rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      return orderId != null && allowedIds.contains(orderId);
    }).toList();

    return (purchases: userOrders, salesReport: null);
  }

  void _retry() {
    setState(() {
      _purchasesFuture = _loadData();
    });
  }

  Future<void> _releaseTable(int tableId, {String? tableNumber}) async {
    try {
      await ApiClient.setTableActive(tableId, true);
      if (!mounted) return;
      final label = tableNumber ?? tableId.toString();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Mesa #$label liberada'),
            backgroundColor: _espresso,
            behavior: SnackBarBehavior.floating,
          ),
        );
      _retry();
    } catch (e) {
      if (!mounted) return;
      final message = ApiClient.isNetworkError(e)
          ? 'Servidor no disponible'
          : e.toString();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: const Color(0xFFB42318),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  int? _extractTableId(dynamic purchase) {
    final raw = purchase['tableId'];
    if (raw is int) return raw;
    return int.tryParse(raw?.toString() ?? '');
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  // Lee el total del pedido o lo calcula sumando los detalles si viene nulo o 0
  double _total(dynamic purchase) {
    final directTotal = _toDouble(
      purchase['total'] ?? purchase['totalAmount'] ?? purchase['amount'],
    );
    if (directTotal > 0) return directTotal;

    final details = purchase['details'];
    if (details is! List) return 0.0;

    return details.fold<double>(0.0, (sum, item) {
      if (item is! Map) return sum;
      final itemTotal = item['subtotal'] ?? item['total'];
      if (itemTotal != null) {
        final parsed = _toDouble(itemTotal);
        if (parsed > 0) return sum + parsed;
      }

      final product = item['product'];
      final unitPrice = _toDouble(
        item['unitPrice'] ??
            item['price'] ??
            (product is Map ? product['price'] : null) ??
            0,
      );
      final quantity = _toDouble(item['quantity'] ?? item['cantidad'] ?? 1);
      return sum + (unitPrice * quantity);
    });
  }

  int _itemCount(dynamic purchase) {
    final details = purchase['details'];
    return details is List ? details.length : 0;
  }

  String _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? 'No especificado' : text;
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = SessionService.instance.isAdmin;

    return Scaffold(
      backgroundColor: _bgCream,
      appBar: AppBar(
        backgroundColor: _bgCream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: _espresso,
        title: Text(
          isAdmin ? 'Todos los Pedidos / Ventas' : 'Mis Pedidos',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _titleDark,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Actualizar',
              icon: const Icon(Icons.refresh_rounded, color: _espresso),
              onPressed: _retry,
            ),
          ),
        ],
      ),
      body: FutureBuilder<_PurchasesData>(
        future: _purchasesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _espresso),
            );
          }

          if (snapshot.hasError) {
            final error = snapshot.error!;
            final isNetwork = ApiClient.isNetworkError(error);
            return ErrorView(
              title: isNetwork ? 'Servidor no disponible' : 'Error del servidor',
              message: isNetwork
                  ? 'No pudimos cargar los pedidos en este momento.\n'
                      'Verifica que el servidor esté encendido e inténtalo de nuevo.'
                  : error.toString(),
              onRetry: _retry,
            );
          }

          final data = snapshot.data;
          final purchases = data?.purchases ?? [];
          final salesReport = data?.salesReport;
          final showSalesReport = isAdmin && salesReport != null;

          if (purchases.isEmpty && !showSalesReport) {
            return const _EmptyPurchasesView();
          }

          final headerCount = showSalesReport ? 2 : 1;

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: purchases.length + headerCount,
            separatorBuilder: (_, index) =>
                SizedBox(height: index < headerCount ? 14 : 12),
            itemBuilder: (context, index) {
              if (showSalesReport && index == 0) {
                return _SalesReportCard(
                  report: salesReport,
                  fallbackOrdersCount: purchases.length,
                );
              }

              if (index == headerCount - 1) {
                return _PurchasesHeaderBanner(
                  orderCount: purchases.length,
                  title: isAdmin ? 'Reporte de Ventas' : 'Mis Pedidos',
                );
              }

              final purchase = purchases[index - headerCount];
              final tableId = _extractTableId(purchase);
              final tableNumber = purchase['table'] is Map
                  ? purchase['table']['tableNumber']?.toString()
                  : null;

              return _PurchaseCard(
                purchase: purchase,
                total: _total(purchase),
                itemCount: _itemCount(purchase),
                text: _text,
                onReleaseTable: (isAdmin && tableId != null)
                    ? () => _releaseTable(tableId, tableNumber: tableNumber)
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}

class _PurchasesHeaderBanner extends StatelessWidget {
  const _PurchasesHeaderBanner({
    required this.orderCount,
    required this.title,
  });

  static const Color _softBlue = Color(0xFFE3F2FD);
  static const Color _espresso = Color(0xFF331B24);
  static const Color _titleDark = Color(0xFF1E1E1E);

  final int orderCount;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: _softBlue,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              size: 28,
              color: _espresso,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _titleDark,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$orderCount ${orderCount == 1 ? 'pedido registrado' : 'pedidos registrados'}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _espresso.withValues(alpha: 0.75),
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

class _SalesReportCard extends StatelessWidget {
  const _SalesReportCard({
    required this.report,
    required this.fallbackOrdersCount,
  });

  static const Color _espresso = Color(0xFF331B24);

  final Map<String, dynamic> report;
  final int fallbackOrdersCount;

  String _formatMoney(dynamic raw) {
    final value = raw is num
        ? raw.toDouble()
        : (double.tryParse(raw?.toString() ?? '') ?? 0.0);
    return '\$${value.toStringAsFixed(2)}';
  }

  String _formatCount(dynamic raw, int fallback) {
    if (raw != null) return raw.toString();
    return fallback.toString();
  }

  @override
  Widget build(BuildContext context) {
    final totalRevenue = report['totalRevenue'] ??
        report['ingresosTotales'] ??
        report['totalSales'] ??
        report['total'] ??
        0;
    final totalOrders = report['totalOrders'] ??
        report['totalPedidos'] ??
        report['ordersCount'];
    final totalClients = report['totalClients'] ??
        report['registeredClients'] ??
        report['clientesRegistrados'] ??
        report['clientsCount'] ??
        0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _espresso,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.analytics_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                'Resumen General de Ventas',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ReportMetric(
                  label: 'Ingresos totales',
                  value: _formatMoney(totalRevenue),
                ),
              ),
              Expanded(
                child: _ReportMetric(
                  label: 'Pedidos',
                  value: _formatCount(totalOrders, fallbackOrdersCount),
                ),
              ),
              Expanded(
                child: _ReportMetric(
                  label: 'Clientes',
                  value: totalClients.toString(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _PurchaseCard extends StatelessWidget {
  const _PurchaseCard({
    required this.purchase,
    required this.total,
    required this.itemCount,
    required this.text,
    this.onReleaseTable,
  });

  static const Color _pastelIceBlue = Color(0xFFEAF2F8);
  static const Color _espresso = Color(0xFF331B24);
  static const Color _titleDark = Color(0xFF1E1E1E);

  final dynamic purchase;
  final double total;
  final int itemCount;
  final String Function(dynamic value) text;
  final VoidCallback? onReleaseTable;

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
                    value: text(purchase['clientId']),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _InfoTile(
                    icon: Icons.table_restaurant_outlined,
                    label: 'Mesa',
                    value: text(purchase['tableId']),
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
                    value: text(purchase['paymentMethod']),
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
            if (onReleaseTable != null) ...[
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

class _EmptyPurchasesView extends StatelessWidget {
  const _EmptyPurchasesView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: Color(0xFFE3F2FD),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                size: 48,
                color: Color(0xFF331B24),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Todavía no hay pedidos registrados',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E1E1E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
