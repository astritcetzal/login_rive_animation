import 'package:flutter/material.dart';
import '../controllers/products_controller.dart';
import '../services/cart_service.dart';
import '../services/session_service.dart';
import 'cart_added_banner.dart';
import 'cart_bottom_sheet.dart';
import 'delete_product_dialog.dart';
import 'product_detail_sheet.dart';
import 'product_form_sheet.dart';

class ProductsSheetActions {
  const ProductsSheetActions._();

  static const Color _bgCream = Color(0xFFF9FAF7);

  static Future<void> openCart(BuildContext context) async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const CartBottomSheet(),
    );

    if (sent == true && context.mounted) {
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

  static void addToCart(
    BuildContext context, {
    required ProductsController controller,
    required dynamic product,
    required void Function(String message, {bool isError}) showMessage,
  }) {
    final id = controller.productIdOf(product);
    if (id == null) {
      showMessage('No se pudo identificar el platillo.', isError: true);
      return;
    }

    final name = controller.productNameOf(product);
    CartService.instance.addProduct(
      productId: id,
      name: name,
      price: controller.productPriceOf(product),
      imageUrl: product['imageUrl']?.toString() ?? '',
      category: controller.categoryNameOf(product),
    );
    showCartAddedNotification(context, name);
  }

  static Future<void> openProductDetail(
    BuildContext context, {
    required ProductsController controller,
    required dynamic product,
    required VoidCallback onAddToCart,
    required VoidCallback onEdit,
  }) {
    return ProductDetailSheet.show(
      context,
      imageUrl: product['imageUrl']?.toString() ?? '',
      name: controller.productNameOf(product),
      category: controller.categoryNameOf(product),
      price: controller.formatPrice(product['price']),
      isAvailable: controller.isAvailableOf(product),
      isAdmin: SessionService.instance.isAdmin,
      onAddToCart: onAddToCart,
      onEdit: onEdit,
    );
  }

  static Future<void> openProductForm(
    BuildContext context, {
    required ProductsController controller,
    required void Function(String message, {bool isError}) showMessage,
    dynamic product,
  }) async {
    final isEditing = product != null;
    final productId = isEditing ? controller.productIdOf(product) : null;
    if (isEditing && productId == null) {
      showMessage('No se encontró el ID del platillo.', isError: true);
      return;
    }

    final categoryOptions = controller.categoryOptions;
    final result = await ProductFormSheet.show(
      context,
      isEditing: isEditing,
      productId: productId,
      initialName: isEditing ? controller.productNameOf(product) : '',
      initialPrice: isEditing ? '${product['price'] ?? ''}' : '',
      initialCategoryId: isEditing
          ? controller.categoryIdOf(product)
          : (categoryOptions.isNotEmpty ? categoryOptions.first.id : null),
      initialImageUrl: isEditing ? (product['imageUrl']?.toString() ?? '') : '',
      initialAvailable: isEditing ? controller.isAvailableOf(product) : true,
      availabilityKey: controller.availabilityKeyFor(product),
      categoryOptions: categoryOptions,
    );

    if (!context.mounted || result == null) return;
    if (result == 'forbidden') {
      showMessage(
        'No tienes permisos de administrador para modificar el menú',
        isError: true,
      );
      return;
    }
    if (result == 'saved') {
      controller.loadProducts();
      showMessage(
        isEditing
            ? 'Platillo actualizado correctamente'
            : 'Platillo registrado correctamente',
      );
    }
  }

  static Future<void> confirmAndDelete(
    BuildContext context, {
    required ProductsController controller,
    required dynamic product,
    required void Function(String message, {bool isError}) showMessage,
  }) async {
    final id = controller.productIdOf(product);
    if (id == null) {
      showMessage('No se encontró el ID del platillo.', isError: true);
      return;
    }

    final confirmed = await DeleteProductDialog.show(
      context,
      productName: controller.productNameOf(product),
    );
    if (confirmed != true) return;

    try {
      await controller.deleteProduct(id);
      if (!context.mounted) return;
      showMessage('Platillo eliminado correctamente');
    } on ProductsForbiddenException catch (e) {
      showMessage(e.message, isError: true);
    } catch (e) {
      showMessage('No se pudo eliminar: $e', isError: true);
    }
  }
}
