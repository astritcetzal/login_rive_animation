import 'package:flutter/foundation.dart';
import '../services/api_client.dart';
import '../widgets/product_form_sheet.dart';

class ProductsForbiddenException implements Exception {
  const ProductsForbiddenException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class ProductsRepository {
  Future<List<dynamic>> getProducts();
  Future<void> deleteProduct(int id);
}

class ApiProductsRepository implements ProductsRepository {
  const ApiProductsRepository();

  @override
  Future<List<dynamic>> getProducts() => ApiClient.getProducts();

  @override
  Future<void> deleteProduct(int id) async {
    try {
      await ApiClient.deleteProduct(id);
    } on ApiForbiddenException catch (e) {
      throw ProductsForbiddenException(e.message);
    }
  }
}

class ProductsController extends ChangeNotifier {
  ProductsController({ProductsRepository? repository})
      : _repository = repository ?? const ApiProductsRepository();

  static const String allCategories = 'Todos';

  final ProductsRepository _repository;

  List<dynamic> _products = const [];
  String _selectedCategory = allCategories;
  String _searchQuery = '';
  bool _isLoading = false;
  bool _hasError = false;

  List<dynamic> get products => List<dynamic>.unmodifiable(_products);
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;

  List<String> get categories {
    final seen = <String>{};
    final result = <String>[allCategories];
    for (final product in _products) {
      final category = categoryNameOf(product);
      if (seen.add(category)) {
        result.add(category);
      }
    }
    return result;
  }

  String get activeCategory {
    final available = categories;
    return available.contains(_selectedCategory)
        ? _selectedCategory
        : allCategories;
  }

  List<dynamic> get filteredProducts {
    final query = _searchQuery.trim().toLowerCase();
    final currentCategory = activeCategory;

    return _products.where((product) {
      final matchesCategory = currentCategory == allCategories ||
          categoryNameOf(product) == currentCategory;
      final matchesQuery = query.isEmpty ||
          productNameOf(product).toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  List<CategoryOption> get categoryOptions {
    final seenIds = <int>{};
    final options = <CategoryOption>[];
    for (final product in _products) {
      final id = categoryIdOf(product);
      if (id != null && seenIds.add(id)) {
        options.add((id: id, name: categoryNameOf(product)));
      }
    }
    return options;
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    _hasError = false;
    notifyListeners();

    try {
      final loaded = await _repository.getProducts();
      _products = List<dynamic>.from(loaded);
      if (!categories.contains(_selectedCategory)) {
        _selectedCategory = allCategories;
      }
    } catch (_) {
      _hasError = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateSearch(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void selectCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void clearFilters() {
    if (_searchQuery.isEmpty && _selectedCategory == allCategories) return;
    _searchQuery = '';
    _selectedCategory = allCategories;
    notifyListeners();
  }

  Future<void> deleteProduct(int id) async {
    await _repository.deleteProduct(id);
    await loadProducts();
  }

  int? productIdOf(dynamic product) {
    final raw = product['productId'] ?? product['id'];
    if (raw is int) return raw;
    return int.tryParse(raw?.toString() ?? '');
  }

  int? categoryIdOf(dynamic product) {
    final category = product['category'];
    final raw =
        (category is Map ? (category['categoryId'] ?? category['id']) : null) ??
            product['categoryId'];
    if (raw is int) return raw;
    return int.tryParse(raw?.toString() ?? '');
  }

  String productNameOf(dynamic product) {
    final rawName = product['name']?.toString().trim();
    return (rawName != null && rawName.isNotEmpty) ? rawName : 'Sin nombre';
  }

  String categoryNameOf(dynamic product) {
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

  bool isAvailableOf(dynamic product) {
    final raw = product['available'] ?? product['disponible'];
    if (raw is bool) return raw;
    if (raw != null) return raw.toString().toLowerCase() == 'true';
    return false;
  }

  double productPriceOf(dynamic product) {
    final rawPrice = product['price'];
    if (rawPrice is num) return rawPrice.toDouble();
    return double.tryParse(rawPrice?.toString() ?? '') ?? 0.0;
  }

  String formatPrice(dynamic rawPrice) {
    if (rawPrice is num) return '\$${rawPrice.toStringAsFixed(2)}';
    final parsed = num.tryParse(rawPrice?.toString() ?? '');
    if (parsed != null) return '\$${parsed.toStringAsFixed(2)}';
    return '\$${rawPrice ?? '0.00'}';
  }

  String availabilityKeyFor(dynamic product) {
    if (product is Map && product.containsKey('disponible')) {
      return 'disponible';
    }
    if (_products.isNotEmpty &&
        _products.first is Map &&
        (_products.first as Map).containsKey('disponible')) {
      return 'disponible';
    }
    return 'available';
  }
}
