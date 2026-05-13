import 'dart:async';
import 'package:flutter/material.dart';
import '../models/order.dart';
import '../models/cart_item.dart';
import '../models/app_notification.dart';
import '../models/payment.dart';
import '../services/firestore_service.dart';

/// Provider for order state management
class OrderProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<Order> _orders = [];
  bool _isLoading = false;
  String? _userId;
  StreamSubscription? _subscription;

  // Getters
  List<Order> get orders => _orders;
  bool get isLoading => _isLoading;

  /// Set user ID and listen to orders
  void setUser(String userId) {
    if (_userId == userId) return;
    _userId = userId;
    _listenToOrders();
  }

  /// Listen to real-time order updates
  void _listenToOrders() {
    if (_userId == null) return;

    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _subscription = _firestoreService.getUserOrders(_userId!).listen(
      (orders) {
        _orders = orders;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Place a new order
  Future<String?> placeOrder({
    required List<CartItem> items,
    required double totalAmount,
    required String shippingAddress,
    required String shippingName,
    required String shippingPhone,
    String paymentMethod = 'Cash on Delivery',
  }) async {
    if (_userId == null) return null;

    _isLoading = true;
    notifyListeners();

    try {
      final order = Order(
        id: '',
        userId: _userId!,
        items: items,
        totalAmount: totalAmount,
        shippingAddress: shippingAddress,
        shippingName: shippingName,
        shippingPhone: shippingPhone,
        status: 'Pending', // Trạng thái mặc định ban đầu
        paymentMethod: paymentMethod,
      );

      final orderId = await _firestoreService.placeOrder(order);

      // BỔ SUNG LẠI LOGIC TẠO BẢN GHI PAYMENT CHO ADMIN DUYỆT
      if (paymentMethod == 'Bank Transfer' || paymentMethod == 'Credit Card') {
        PaymentMethod mappedMethod = PaymentMethod.bank_transfer;
        if (paymentMethod == 'Credit Card') mappedMethod = PaymentMethod.stripe;

        final paymentRecord = Payment(
          id: orderId,
          orderId: orderId,
          userId: _userId!,
          amount: totalAmount,
          method: mappedMethod,
          status: PaymentStatus.pending_verification,
          description: 'Thanh toán đơn hàng #$orderId',
        );

        await _firestoreService.createPaymentRecord(paymentRecord);
      }
      // --------------------------------------------------------------------------------

      // Create a notification for the order
      await _firestoreService.createNotification(
        AppNotification(
          id: '',
          userId: _userId!,
          title: 'Order Placed Successfully! 🎉',
          body:
              'Your order #${orderId.substring(0, 8)} has been placed and is being processed.',
          type: 'order',
          orderId: orderId,
        ),
      );

      _isLoading = false;
      notifyListeners();
      return orderId;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Clear state on logout
  void clearState() {
    _subscription?.cancel();
    _orders = [];
    _userId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}