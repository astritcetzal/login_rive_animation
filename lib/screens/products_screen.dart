import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../services/api_client.dart';
import '../services/cart_service.dart';
import '../services/session_service.dart';
import '../services/supabase_auth_service.dart';
import '../widgets/ai_assistant_sheet.dart';
import '../widgets/cart_added_banner.dart';
import '../widgets/cart_bottom_sheet.dart';
import '../widgets/error_view.dart';
import '../widgets/product_card.dart';
import '../widgets/product_detail_sheet.dart';
import '../widgets/product_form_sheet.dart';
import 'login_screen.dart';
import 'purchases_screen.dart';
import 'settings_profile_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  static const Color _bgCream = Color(0xFFF9FAF7);
  static const Color _green = Color(0xFF6BB359);
  static const Color _darkGreen = Color(0xFF4E8F3E);
  static const Color _espresso = Color(0xFF1E241E);
  static const String _allCategories = 'Todos';

  late Future<List<dynamic>> _productsFuture;
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _selectedCategory = _allCategories;
  List<dynamic> _latestProducts = const [];

  @override
  void initState() {
    super.initState();
    _productsFuture = ApiClient.getProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _retry() {
    setState(() {
      _productsFuture = ApiClient.getProducts();
    });
  }

  Future<void> _logout() async {
    ApiClient.logout();
    await FirebaseAuth.instance.signOut();
    try {
      await SupabaseAuthService.instance.signOut();
    } catch (_) {}

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openPurchases() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PurchasesScreen()),
    );
  }

  void _openSettingsProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsProfileScreen()),
    );
  }

  void _openAiAssistant() {
    AiAssistantSheet.show(
      context,
      products: _latestProducts,
    );
  }

  Future<void> _openCart() async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const CartBottomSheet(),
    );

    if (sent == true && mounted) {
      showTopBannerNotification(
        context,
        message: '¡Pedido confirmado! Tu orden fue registrada',
        backgroundColor: const Color(0xFFFFF7ED),
        borderColor: const Color(0xFFD97706),
        textColor: const Color(0xFF78350F),
        lottieAsset: null,
        icon: Icons.check_circle_rounded,
        duration: const Duration(milliseconds: 2400),
      );
    }
  }

  void _addToCart(dynamic product) {
    final id = _productId(product);
    if (id == null) {
      _showMessage('No se pudo identificar el platillo.', isError: true);
      return;
    }

    final rawPrice = product['price'];
    final price = rawPrice is num
        ? rawPrice.toDouble()
        : (double.tryParse(rawPrice?.toString() ?? '') ?? 0.0);

    final name = _productName(product);
    CartService.instance.addProduct(
      productId: id,
      name: name,
      price: price,
      imageUrl: product['imageUrl']?.toString() ?? '',
      category: _categoryName(product),
    );
    showCartAddedNotification(context, name);
  }

  Future<void> _openProductDetail(dynamic product) async {
    await ProductDetailSheet.show(
      context,
      imageUrl: product['imageUrl']?.toString() ?? '',
      name: _productName(product),
      category: _categoryName(product),
      price: _formatPrice(product['price']),
      isAvailable: _isAvailable(product),
      isAdmin: SessionService.instance.isAdmin,
      onAddToCart: () => _addToCart(product),
      onEdit: () => _openProductForm(product: product),
    );
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = _allCategories;
    });
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? const Color(0xFFB42318) : _darkGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  int? _productId(dynamic product) {
    final raw = product['productId'] ?? product['id'];
    if (raw is int) return raw;
    return int.tryParse(raw?.toString() ?? '');
  }

  int? _categoryId(dynamic product) {
    final category = product['category'];
    final raw =
        (category is Map ? (category['categoryId'] ?? category['id']) : null) ??
            product['categoryId'];
    if (raw is int) return raw;
    return int.tryParse(raw?.toString() ?? '');
  }

  String _productName(dynamic product) {
    final rawName = product['name']?.toString().trim();
    return (rawName != null && rawName.isNotEmpty) ? rawName : 'Sin nombre';
  }

  String _categoryName(dynamic product) {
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

  bool _isAvailable(dynamic product) {
    final raw = product['available'] ?? product['disponible'];
    if (raw is bool) return raw;
    if (raw != null) return raw.toString().toLowerCase() == 'true';
    return false;
  }

  String _availabilityKey(dynamic product) {
    if (product is Map && product.containsKey('disponible')) {
      return 'disponible';
    }
    if (_latestProducts.isNotEmpty &&
        _latestProducts.first is Map &&
        (_latestProducts.first as Map).containsKey('disponible')) {
      return 'disponible';
    }
    return 'available';
  }

  String _formatPrice(dynamic rawPrice) {
    if (rawPrice is num) {
      return '\$${rawPrice.toStringAsFixed(2)}';
    }
    final parsed = num.tryParse(rawPrice?.toString() ?? '');
    if (parsed != null) {
      return '\$${parsed.toStringAsFixed(2)}';
    }
    return '\$${rawPrice ?? '0.00'}';
  }

  List<String> _extractCategories(List<dynamic> products) {
    final seen = <String>{};
    final categories = <String>[_allCategories];

    for (final product in products) {
      final category = _categoryName(product);
      if (seen.add(category)) {
        categories.add(category);
      }
    }

    return categories;
  }

  List<CategoryOption> _extractCategoryOptions(List<dynamic> products) {
    final seenIds = <int>{};
    final options = <CategoryOption>[];

    for (final product in products) {
      final id = _categoryId(product);
      if (id != null && seenIds.add(id)) {
        options.add((id: id, name: _categoryName(product)));
      }
    }

    return options;
  }

  List<dynamic> _filterProducts(List<dynamic> products) {
    final query = _searchQuery.trim().toLowerCase();

    return products.where((product) {
      final matchesCategory = _selectedCategory == _allCategories ||
          _categoryName(product) == _selectedCategory;
      final matchesQuery =
          query.isEmpty || _productName(product).toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  int _crossAxisCountForWidth(double width) {
    if (width < 420) return 1;
    if (width < 600) return 2;
    if (width < 950) return 3;
    return 4;
  }

  Future<void> _openProductForm({dynamic product}) async {
    final isEditing = product != null;
    final productId = isEditing ? _productId(product) : null;
    if (isEditing && productId == null) {
      _showMessage('No se encontró el ID del platillo.', isError: true);
      return;
    }

    final categoryOptions = _extractCategoryOptions(_latestProducts);
    final availabilityKey = _availabilityKey(product);

    final result = await ProductFormSheet.show(
      context,
      isEditing: isEditing,
      productId: productId,
      initialName: isEditing ? _productName(product) : '',
      initialPrice: isEditing ? '${product['price'] ?? ''}' : '',
      initialCategoryId: isEditing
          ? _categoryId(product)
          : (categoryOptions.isNotEmpty ? categoryOptions.first.id : null),
      initialImageUrl: isEditing ? (product['imageUrl']?.toString() ?? '') : '',
      initialAvailable: isEditing ? _isAvailable(product) : true,
      availabilityKey: availabilityKey,
      categoryOptions: categoryOptions,
    );

    if (!mounted || result == null) return;

    if (result == 'forbidden') {
      _showMessage(
        'No tienes permisos de administrador para modificar el menú',
        isError: true,
      );
      return;
    }

    if (result == 'saved') {
      _retry();
      _showMessage(
        isEditing
            ? 'Platillo actualizado correctamente'
            : 'Platillo registrado correctamente',
      );
    }
  }

  Future<void> _confirmAndDelete(dynamic product) async {
    final id = _productId(product);
    if (id == null) {
      _showMessage('No se encontró el ID del platillo.', isError: true);
      return;
    }

    final name = _productName(product);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _bgCream,
        title: const Text('Eliminar platillo'),
        content: Text('¿Seguro que deseas eliminar "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB42318),
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ApiClient.deleteProduct(id);
      if (!mounted) return;
      _retry();
      _showMessage('Platillo eliminado correctamente');
    } on ApiForbiddenException catch (e) {
      _showMessage(e.message, isError: true);
    } catch (e) {
      _showMessage('No se pudo eliminar: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = _crossAxisCountForWidth(width);

    return ListenableBuilder(
      listenable: SessionService.instance,
      builder: (context, _) {
        final isAdmin = SessionService.instance.isAdmin == true;

        return Scaffold(
      backgroundColor: _bgCream,
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              onPressed: () => _openProductForm(),
              backgroundColor: _green,
              foregroundColor: Colors.white,
              tooltip: 'Nuevo platillo',
              child: const Icon(Icons.add_rounded),
            )
          : FloatingActionButton(
              onPressed: _openAiAssistant,
              shape: const CircleBorder(),
              backgroundColor: _green,
              foregroundColor: Colors.white,
              elevation: 4,
              tooltip: 'Asistente de compras',
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.smart_toy_rounded, size: 26),
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: const Color(0xFFB7F0A5),
                        shape: BoxShape.circle,
                        border: Border.all(color: _green, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      appBar: AppBar(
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
                    onPressed: _openCart,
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
          Center(
            child: IconButton(
              tooltip: isAdmin
                  ? 'Todos los Pedidos / Reporte de Ventas'
                  : 'Mis Pedidos',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 40,
                minHeight: 40,
              ),
              icon: Icon(
                isAdmin
                    ? Icons.analytics_outlined
                    : Icons.receipt_long_outlined,
                size: 24,
                color: _espresso,
              ),
              onPressed: _openPurchases,
            ),
          ),
          const SizedBox(width: 10),
          Center(
            child: IconButton(
              tooltip: 'Perfil y configuración',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 40,
                minHeight: 40,
              ),
              icon: const Icon(
                Icons.person_outline_rounded,
                size: 24,
                color: _espresso,
              ),
              onPressed: _openSettingsProfile,
            ),
          ),
          const SizedBox(width: 10),
          Center(
            child: IconButton(
              tooltip: 'Cerrar sesión',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 40,
                minHeight: 40,
              ),
              icon: const Icon(
                Icons.logout_rounded,
                size: 24,
                color: _espresso,
              ),
              onPressed: _logout,
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'COCINA MEXICANA',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: _darkGreen,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '¿Qué se te antoja hoy?',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: _espresso,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 16, left: 8),
                  child: SizedBox(
                    width: 72,
                    height: 64,
                    child: Lottie.asset(
                      'assets/food_delivery.json',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: _green),
                  );
                }

                if (snapshot.hasError) {
                  return ErrorView(
                    title: 'Servidor no disponible',
                    message:
                        'No pudimos conectar con el servicio en este momento. Verifica tu conexión e inténtalo de nuevo.',
                    onRetry: _retry,
                  );
                }

                final products = snapshot.data ?? [];
                _latestProducts = products;

                if (products.isEmpty) {
                  return const _EmptyStateView(
                    icon: Icons.restaurant_menu_rounded,
                    message: 'No hay platillos disponibles',
                  );
                }

                final categories = _extractCategories(products);
                final activeCategory = categories.contains(_selectedCategory)
                    ? _selectedCategory
                    : _allCategories;
                final filteredProducts = _filterProducts(products);

                return Column(
                  children: [
                    _SearchAndFilterBar(
                      controller: _searchController,
                      searchQuery: _searchQuery,
                      categories: categories,
                      selectedCategory: activeCategory,
                      onSearchChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                      onClearSearch: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                      onCategorySelected: (category) {
                        setState(() {
                          _selectedCategory = category;
                        });
                      },
                    ),
                    Expanded(
                      child: filteredProducts.isEmpty
                          ? _EmptyStateView(
                              icon: Icons.search_off_rounded,
                              message:
                                  'No se encontraron platillos con ese filtro',
                              actionLabel: 'Limpiar filtros',
                              onAction: _clearFilters,
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 88),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                mainAxisExtent: 274,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                              ),
                              itemCount: filteredProducts.length,
                              itemBuilder: (context, index) {
                                final product = filteredProducts[index];
                                return ProductCard(
                                  product: product,
                                  isAdmin: isAdmin,
                                  onTap: () => _openProductDetail(product),
                                  onAddToCart: () => _addToCart(product),
                                  onEdit: isAdmin
                                      ? () => _openProductForm(product: product)
                                      : null,
                                  onDelete: isAdmin
                                      ? () => _confirmAndDelete(product)
                                      : null,
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
        );
      },
    );
  }
}

class _SearchAndFilterBar extends StatelessWidget {
  const _SearchAndFilterBar({
    required this.controller,
    required this.searchQuery,
    required this.categories,
    required this.selectedCategory,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onCategorySelected,
  });

  static const Color _green = Color(0xFF6BB359);
  static const Color _espresso = Color(0xFF1E241E);
  static const Color _earthMuted = Color(0xFF5F6B5E);
  static const Color _sandBorder = Color(0xFFE5EAE2);
  static const Color _chipBorder = Color(0xFFE2E8DF);

  final TextEditingController controller;
  final String searchQuery;
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: _sandBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              controller: controller,
              onChanged: onSearchChanged,
              textInputAction: TextInputAction.search,
              style: const TextStyle(color: _espresso),
              decoration: InputDecoration(
                hintText: 'Buscar platillo...',
                hintStyle: const TextStyle(
                  color: _earthMuted,
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _green,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: _earthMuted,
                        ),
                        onPressed: onClearSearch,
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: const BorderSide(
                    color: _green,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = categories[index];
              final isSelected = category == selectedCategory;

              return ChoiceChip(
                label: Text(category),
                selected: isSelected,
                onSelected: (_) => onCategorySelected(category),
                showCheckmark: false,
                selectedColor: _green,
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: isSelected ? _green : _chipBorder,
                ),
                shape: const StadiumBorder(),
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : _espresso,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _EmptyStateView extends StatelessWidget {
  const _EmptyStateView({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight =
            (constraints.maxHeight - 32).clamp(0.0, double.infinity);

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8F3E5),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 48,
                        color: const Color(0xFF4E8F3E),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E241E),
                      ),
                    ),
                    if (actionLabel != null && onAction != null) ...[
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: onAction,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF6BB359),
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(actionLabel!),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
