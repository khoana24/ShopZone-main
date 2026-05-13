import 'package:flutter_test/flutter_test.dart';
import 'package:ck/models/cart_item.dart';

/// Unit test for cart total calculation logic
void main() {
  group('Cart Total Calculation', () {
    test('single item total price should be price * quantity', () {
      final item = CartItem(
        id: 'test_1',
        productId: 'prod_1',
        productName: 'Test Product',
        productImage: '',
        price: 29.99,
        quantity: 3,
      );

      expect(item.totalPrice, closeTo(89.97, 0.01));
    });

    test('cart total should sum all item totals', () {
      final items = [
        CartItem(
          id: 'test_1',
          productId: 'prod_1',
          productName: 'Headphones',
          productImage: '',
          price: 79.99,
          quantity: 1,
        ),
        CartItem(
          id: 'test_2',
          productId: 'prod_2',
          productName: 'Watch',
          productImage: '',
          price: 199.99,
          quantity: 2,
        ),
        CartItem(
          id: 'test_3',
          productId: 'prod_3',
          productName: 'Speaker',
          productImage: '',
          price: 49.99,
          quantity: 1,
        ),
      ];

      // Replicate CartProvider.totalPrice logic
      final totalPrice =
          items.fold<double>(0, (sum, item) => sum + item.totalPrice);

      // 79.99 + (199.99 * 2) + 49.99 = 529.96
      expect(totalPrice, closeTo(529.96, 0.01));
    });

    test('quantity of 0 should result in 0 total', () {
      final item = CartItem(
        id: 'test_1',
        productId: 'prod_1',
        productName: 'Test Product',
        productImage: '',
        price: 100.00,
        quantity: 0,
      );

      expect(item.totalPrice, 0.0);
    });

    test('total item count should sum all quantities', () {
      final items = [
        CartItem(
            id: '1',
            productId: 'p1',
            productName: 'A',
            productImage: '',
            price: 10,
            quantity: 2),
        CartItem(
            id: '2',
            productId: 'p2',
            productName: 'B',
            productImage: '',
            price: 20,
            quantity: 3),
      ];

      final totalItems =
          items.fold<int>(0, (sum, item) => sum + item.quantity);
      expect(totalItems, 5);
    });
  });
}
