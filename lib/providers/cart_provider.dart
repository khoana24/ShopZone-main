import 'dart:async';
import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../services/firestore_service.dart';

/// Provider for shopping cart state management
class CartProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<CartItem> _items = [];
  String? _userId;
  bool _isLoading = false;
  StreamSubscription? _subscription;

  // Getters
  List<CartItem> get items => _items;
  bool get isLoading => _isLoading;
  int get itemCount => _items.length;
  int get totalItems => _items.fold(0, (sum, item) => sum + item.quantity);

  /// Calculate total price of all cart items
  double get totalPrice =>
      _items.fold(0, (sum, item) => sum + item.totalPrice);

  /// Set user ID and start listening to cart changes
  void setUser(String userId) {
    if (_userId == userId) return;
    _userId = userId;
    _listenToCart();
  }

  /// Listen to real-time cart updates from Firestore
  void _listenToCart() {
    if (_userId == null) return;

    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _subscription = _firestoreService.getCartItems(_userId!).listen(
      (items) {
        _items = items;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Add a product to the cart
  Future<bool> addToCart(Product product, {int quantity = 1}) async {
    if (_userId == null || _userId!.isEmpty) {
      debugPrint("Lỗi: _userId chưa được khởi tạo trong CartProvider");
      return false;
    }

    try {
      final cartItem = CartItem(
        id: '',
        productId: product.id,
        productName: product.name,
        productImage: product.imageUrl,
        price: product.price,
        quantity: quantity,
      );

      await _firestoreService.addToCart(_userId!, cartItem);
      return true;
    } catch (e) {
      debugPrint("Lỗi thêm vào giỏ hàng: $e");
      return false;
    }
  }

  /// Update quantity of a cart item
  Future<void> updateQuantity(String cartItemId, int quantity) async {
    if (_userId == null) return;
    await _firestoreService.updateCartQuantity(_userId!, cartItemId, quantity);
  }

  /// Remove an item from cart
  Future<void> removeItem(String cartItemId) async {
    if (_userId == null) return;
    await _firestoreService.removeFromCart(_userId!, cartItemId);
  }

  /// Clear the entire cart
  Future<void> clearCart() async {
    if (_userId == null) return;
    await _firestoreService.clearCart(_userId!);
  }

  /// Clear state on logout
  void clearState() {
    _subscription?.cancel();
    _items = [];
    _userId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
