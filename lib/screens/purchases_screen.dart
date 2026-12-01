import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../services/api_client.dart';
import '../services/session_service.dart';
import '../widgets/error_view.dart';
import '../widgets/order_card.dart';

typedef _PurchasesData = ({
  List<dynamic> purchases,
  Map<String, dynamic>? salesReport,
  int clientsCount,
});

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  static const Color _bgCream = Color(0xFFF9FAF7);
  static const Color _green = Color(0xFF6BB359);
  static const Color _darkGreen = Color(0xFF4E8F3E);
  static const Color _espresso = Color(0xFF1E241E);

  late Future<_PurchasesData> _purchasesFuture;

  @override
  void initState() {
    super.initState();
    _purchasesFuture = _loadData();
  }

  Future<_PurchasesData> _loadData() async {
    if (SessionService.instance.idCliente == null) {
      await SessionService.instance.syncCurrentUser();
    }

    if (SessionService.instance.isAdmin) {
      final orders = await ApiClient.getOrders();
      Map<String, dynamic>? report;
      try {
        report = await ApiClient.getSalesReport();
      } catch (_) {
        report = null;
      }

      List<dynamic>? clients;
      try {
        clients = await ApiClient.getClients();
      } catch (_) {
        clients = null;
      }

      final clientsCount = _countClientsFromEndpoints(clients, orders);
      return (
        purchases: orders,
        salesReport: report,
        clientsCount: clientsCount,
      );
    }

    final int? clientId = SessionService.instance.idCliente;
    if (clientId == null) {
      throw StateError(
        'No se obtuvo idCliente desde POST /clients/sync.',
      );
    }

    final clientOrders = await ApiClient.getOrdersByClient(clientId);
    return (purchases: clientOrders, salesReport: null, clientsCount: 0);
  }

  int _countClientsFromEndpoints(
    List<dynamic>? clients,
    List<dynamic> orders,
  ) {
    if (clients != null && clients.isNotEmpty) {
      final hasRoleField = clients.any(
        (c) => c is Map && (c['rol'] ?? c['role']) != null,
      );

      if (hasRoleField) {
        return clients.where((c) {
          if (c is! Map) return false;
          final rol = (c['rol'] ?? c['role'])?.toString().trim().toUpperCase();
          final isAdminFlag = c['isAdmin'] == true || c['admin'] == true;
          return rol == 'CLIENTE' && !isAdminFlag;
        }).length;
      }

      final adminEmail =
          (dotenv.env['ADMIN_EMAIL'] ?? '').trim().toLowerCase();
      if (adminEmail.isNotEmpty) {
        return clients.where((c) {
          if (c is! Map) return false;
          final isAdminFlag = c['isAdmin'] == true || c['admin'] == true;
          final email = (c['email'] ?? c['correo'] ?? '')
              .toString()
              .trim()
              .toLowerCase();
          return !isAdminFlag && email != adminEmail;
        }).length;
      }
    }

    final uniqueClientIds = <int>{};
    for (final order in orders) {
      if (order is! Map) continue;
      final rawId = order['clientId'] ??
          order['idCliente'] ??
          (order['client'] is Map
              ? (order['client']['idCliente'] ??
                  order['client']['clientId'] ??
                  order['client']['id'])
              : null);
      final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      if (id != null) uniqueClientIds.add(id);
    }
    return uniqueClientIds.length;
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
            backgroundColor: _darkGreen,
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
            color: _espresso,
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
              child: CircularProgressIndicator(color: _green),
            );
          }

          if (snapshot.hasError) {
            final error = snapshot.error!;
            final isNetwork = ApiClient.isNetworkError(error);
            return ErrorView(
              title: isNetwork ? 'Servidor no disponible' : 'Error del servidor',
              message: isNetwork
                  ? 'No pudimos conectar con el servicio en este momento. Verifica tu conexión e inténtalo de nuevo.'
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
                  clientsCount: data?.clientsCount ?? 0,
                );
              }

              if (index == headerCount - 1) {
                if (isAdmin) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Historial de órdenes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: _espresso,
                        ),
                      ),
                    ),
                  );
                }
                return _PurchasesHeaderBanner(
                  orderCount: purchases.length,
                  title: 'Mis Pedidos',
                );
              }

              final purchase = purchases[index - headerCount];
              final tableId = _extractTableId(purchase);
              final tableNumber = purchase['table'] is Map
                  ? purchase['table']['tableNumber']?.toString()
                  : null;

              return OrderCard(
                purchase: purchase,
                total: _total(purchase),
                itemCount: _itemCount(purchase),
                isAdmin: isAdmin,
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

  static const Color _softGreen = Color(0xFFE8F3E5);
  static const Color _darkGreen = Color(0xFF4E8F3E);
  static const Color _espresso = Color(0xFF1E241E);
  static const Color _earthMuted = Color(0xFF5F6B5E);

  final int orderCount;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: _softGreen,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5EAE2)),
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
              color: _darkGreen,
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
                    color: _espresso,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$orderCount ${orderCount == 1 ? 'pedido registrado' : 'pedidos registrados'}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _earthMuted,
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
    required this.clientsCount,
  });

  static const Color _darkGreen = Color(0xFF4E8F3E);

  final Map<String, dynamic> report;
  final int fallbackOrdersCount;
  final int clientsCount;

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

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _darkGreen,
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
                  value: clientsCount.toString(),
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
                color: Color(0xFFE8F3E5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                size: 48,
                color: Color(0xFF4E8F3E),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Todavía no hay pedidos registrados',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E241E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
