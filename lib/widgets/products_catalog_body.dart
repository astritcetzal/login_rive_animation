import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../controllers/products_controller.dart';
import 'empty_state_view.dart';
import 'error_view.dart';
import 'product_card.dart';
import 'products_search_filter_bar.dart';

class ProductsHeader extends StatelessWidget {
  const ProductsHeader({super.key});

  static const Color _darkGreen = Color(0xFF4E8F3E);
  static const Color _espresso = Color(0xFF1E241E);

  @override
  Widget build(BuildContext context) {
    return Padding(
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
    );
  }
}

class ProductsFab extends StatelessWidget {
  const ProductsFab({
    super.key,
    required this.isAdmin,
    required this.onAddProduct,
    required this.onOpenAssistant,
  });

  static const Color _green = Color(0xFF6BB359);

  final bool isAdmin;
  final VoidCallback onAddProduct;
  final VoidCallback onOpenAssistant;

  @override
  Widget build(BuildContext context) {
    if (isAdmin) {
      return FloatingActionButton(
        onPressed: onAddProduct,
        backgroundColor: _green,
        foregroundColor: Colors.white,
        tooltip: 'Nuevo platillo',
        child: const Icon(Icons.add_rounded),
      );
    }

    return FloatingActionButton(
      onPressed: onOpenAssistant,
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
    );
  }
}

class ProductsCatalogBody extends StatelessWidget {
  const ProductsCatalogBody({
    super.key,
    required this.controller,
    required this.searchController,
    required this.isAdmin,
    required this.crossAxisCount,
    required this.onClearFilters,
    required this.onProductTap,
    required this.onAddToCart,
    required this.onEditProduct,
    required this.onDeleteProduct,
  });

  static const Color _green = Color(0xFF6BB359);

  final ProductsController controller;
  final TextEditingController searchController;
  final bool isAdmin;
  final int crossAxisCount;
  final VoidCallback onClearFilters;
  final ValueChanged<dynamic> onProductTap;
  final ValueChanged<dynamic> onAddToCart;
  final ValueChanged<dynamic> onEditProduct;
  final ValueChanged<dynamic> onDeleteProduct;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator(color: _green));
    }
    if (controller.hasError) {
      return ErrorView(
        title: 'Servidor no disponible',
        message:
            'No pudimos conectar con el servicio en este momento. Verifica tu conexión e inténtalo de nuevo.',
        onRetry: controller.loadProducts,
      );
    }
    if (controller.products.isEmpty) {
      return const EmptyStateView(
        icon: Icons.restaurant_menu_rounded,
        message: 'No hay platillos disponibles',
      );
    }

    final filtered = controller.filteredProducts;
    return Column(
      children: [
        ProductsSearchFilterBar(
          controller: searchController,
          searchQuery: controller.searchQuery,
          categories: controller.categories,
          selectedCategory: controller.activeCategory,
          onSearchChanged: controller.updateSearch,
          onClearSearch: () {
            searchController.clear();
            controller.updateSearch('');
          },
          onCategorySelected: controller.selectCategory,
        ),
        Expanded(
          child: filtered.isEmpty
              ? EmptyStateView(
                  icon: Icons.search_off_rounded,
                  message: 'No se encontraron platillos con ese filtro',
                  actionLabel: 'Limpiar filtros',
                  onAction: onClearFilters,
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 88),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisExtent: 274,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    return ProductCard(
                      product: product,
                      isAdmin: isAdmin,
                      onTap: () => onProductTap(product),
                      onAddToCart: () => onAddToCart(product),
                      onEdit: isAdmin ? () => onEditProduct(product) : null,
                      onDelete: isAdmin ? () => onDeleteProduct(product) : null,
                    );
                  },
                ),
        ),
      ],
    );
  }
}
