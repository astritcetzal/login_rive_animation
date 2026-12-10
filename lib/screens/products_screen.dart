import 'package:flutter/material.dart';
import '../controllers/products_controller.dart';
import '../services/auth_service.dart';
import '../services/session_service.dart';
import '../widgets/ai_assistant_sheet.dart';
import '../widgets/products_app_bar.dart';
import '../widgets/products_catalog_body.dart';
import '../widgets/products_sheets.dart';
import 'login_screen.dart';
import 'purchases_screen.dart';
import 'settings_profile_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({
    super.key,
    this.controller,
    this.authService,
  });

  final ProductsController? controller;
  final AuthServiceContract? authService;

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  static const Color _bgCream = Color(0xFFF9FAF7);
  static const Color _darkGreen = Color(0xFF4E8F3E);

  late final ProductsController _controller;
  late final bool _ownsController;
  late final AuthServiceContract _authService;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? ProductsController();
    _authService = widget.authService ?? AuthService.instance;
    _controller.loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await _authService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _pushScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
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

  int _crossAxisCountForWidth(double width) {
    if (width < 420) return 1;
    if (width < 600) return 2;
    if (width < 950) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final crossAxisCount =
        _crossAxisCountForWidth(MediaQuery.of(context).size.width);

    return ListenableBuilder(
      listenable: Listenable.merge([SessionService.instance, _controller]),
      builder: (context, _) {
        final isAdmin = SessionService.instance.isAdmin == true;

        return Scaffold(
          backgroundColor: _bgCream,
          floatingActionButton: ProductsFab(
            isAdmin: isAdmin,
            onAddProduct: () => ProductsSheetActions.openProductForm(
              context,
              controller: _controller,
              showMessage: _showMessage,
            ),
            onOpenAssistant: () => AiAssistantSheet.show(
              context,
              products: _controller.products,
            ),
          ),
          appBar: ProductsAppBar(
            isAdmin: isAdmin,
            onOpenCart: () => ProductsSheetActions.openCart(context),
            onOpenPurchases: () => _pushScreen(const PurchasesScreen()),
            onOpenProfile: () => _pushScreen(const SettingsProfileScreen()),
            onLogout: _logout,
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ProductsHeader(),
              const SizedBox(height: 8),
              Expanded(
                child: ProductsCatalogBody(
                  controller: _controller,
                  searchController: _searchController,
                  isAdmin: isAdmin,
                  crossAxisCount: crossAxisCount,
                  onClearFilters: () {
                    _searchController.clear();
                    _controller.clearFilters();
                  },
                  onProductTap: (product) =>
                      ProductsSheetActions.openProductDetail(
                    context,
                    controller: _controller,
                    product: product,
                    onAddToCart: () => ProductsSheetActions.addToCart(
                      context,
                      controller: _controller,
                      product: product,
                      showMessage: _showMessage,
                    ),
                    onEdit: () => ProductsSheetActions.openProductForm(
                      context,
                      controller: _controller,
                      showMessage: _showMessage,
                      product: product,
                    ),
                  ),
                  onAddToCart: (product) => ProductsSheetActions.addToCart(
                    context,
                    controller: _controller,
                    product: product,
                    showMessage: _showMessage,
                  ),
                  onEditProduct: (product) =>
                      ProductsSheetActions.openProductForm(
                    context,
                    controller: _controller,
                    showMessage: _showMessage,
                    product: product,
                  ),
                  onDeleteProduct: (product) =>
                      ProductsSheetActions.confirmAndDelete(
                    context,
                    controller: _controller,
                    product: product,
                    showMessage: _showMessage,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
