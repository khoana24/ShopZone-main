import 'package:cloud_firestore/cloud_firestore.dart';
import 'cart_item.dart';

/// Order model — represents a completed purchase
class Order {
  final String id;
  final String userId;
  final List<CartItem> items;
  final double totalAmount;
  final String shippingAddress;
  final String shippingName;
  final String shippingPhone;
  final String status;
  final String paymentMethod;
  final DateTime createdAt;

  Order({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    required this.shippingAddress,
    required this.shippingName,
    required this.shippingPhone,
    this.status = 'Pending',
    this.paymentMethod = 'Cash on Delivery',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Create Order from Firestore document
  factory Order.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final itemsList = (data['items'] as List<dynamic>?) ?? [];
    return Order(
      id: doc.id,
      userId: data['userId'] ?? '',
      items: itemsList.map((item) {
        return CartItem(
          id: item['productId'] ?? '',
          productId: item['productId'] ?? '',
          productName: item['productName'] ?? '',
          productImage: item['productImage'] ?? '',
          price: (item['price'] ?? 0).toDouble(),
          quantity: item['quantity'] ?? 1,
        );
      }).toList(),
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      shippingAddress: data['shippingAddress'] ?? '',
      shippingName: data['shippingName'] ?? '',
      shippingPhone: data['shippingPhone'] ?? '',
      status: data['status'] ?? 'Pending',
      paymentMethod: data['paymentMethod'] ?? 'Cash on Delivery',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert Order to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'items': items.map((item) => item.toFirestore()).toList(),
      'totalAmount': totalAmount,
      'shippingAddress': shippingAddress,
      'shippingName': shippingName,
      'shippingPhone': shippingPhone,
      'status': status,
      'paymentMethod': paymentMethod,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
