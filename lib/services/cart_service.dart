import 'package:flutter/foundation.dart';

class CartItem {
  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.category,
    this.quantity = 1,
  });

  final int productId;
  final String name;
  final double price;
  final String imageUrl;
  final String category;
  int quantity;

  double get subtotal => price * quantity;
}

/// Servicio reactivo para administrar los platillos de la canasta del cliente.
class CartService extends ChangeNotifier {
  CartService._();

  static final CartService instance = CartService._();

  final Map<int, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList(growable: false);

  int get totalItems =>
      _items.values.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal =>
      _items.values.fold(0.0, (sum, item) => sum + item.subtotal);

  double get total => subtotal;

  bool get isEmpty => _items.isEmpty;

  void addProduct({
    required int productId,
    required String name,
    required double price,
    required String imageUrl,
    required String category,
  }) {
    final existing = _items[productId];
    if (existing != null) {
      existing.quantity += 1;
    } else {
      _items[productId] = CartItem(
        productId: productId,
        name: name,
        price: price,
        imageUrl: imageUrl,
        category: category,
      );
    }
    notifyListeners();
  }

  void increment(int productId) {
    final existing = _items[productId];
    if (existing == null) return;
    existing.quantity += 1;
    notifyListeners();
  }

  void decrement(int productId) {
    final existing = _items[productId];
    if (existing == null) return;
    if (existing.quantity <= 1) {
      _items.remove(productId);
    } else {
      existing.quantity -= 1;
    }
    notifyListeners();
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}
