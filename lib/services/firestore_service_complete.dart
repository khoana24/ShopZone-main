// lib/services/firestore_service_complete.dart
// Chứa tất cả các operations cho Firestore Database

import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/product.dart';
import '../models/cart_item.dart';
import '../models/order.dart' as order_model;
import '../models/app_notification.dart';
import '../models/message.dart';

class FirestoreServiceComplete {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ==================== PRODUCTS ====================
  
  /// Lấy danh sách sản phẩm theo danh mục với lọc giá
  Future<List<Product>> getProductsByCategory(
    String categoryId, {
    int minPrice = 0,
    int maxPrice = 999999999,
    int limit = 20,
  }) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('products')
          .where('categoryId', isEqualTo: categoryId)
          .where('isActive', isEqualTo: true)
          .where('price', isGreaterThanOrEqualTo: minPrice)
          .where('price', isLessThanOrEqualTo: maxPrice)
          .orderBy('price')
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => Product.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error fetching products: $e');
    }
  }

  /// Lấy sản phẩm nổi bật trong danh mục
  Future<List<Product>> getFeaturedProducts(String categoryId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('products')
          .where('categoryId', isEqualTo: categoryId)
          .where('isFeatured', isEqualTo: true)
          .where('isActive', isEqualTo: true)
          .orderBy('rating', descending: true)
          .limit(10)
          .get();

      return snapshot.docs
          .map((doc) => Product.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error fetching featured products: $e');
    }
  }

  /// Lấy chi tiết sản phẩm
  Future<Product?> getProduct(String productId) async {
    try {
      DocumentSnapshot doc =
          await _db.collection('products').doc(productId).get();

      if (!doc.exists) return null;

      return Product.fromFirestore(doc);
    } catch (e) {
      throw Exception('Error fetching product: $e');
    }
  }

  /// Tìm kiếm sản phẩm theo tên
  Future<List<Product>> searchProducts(String query) async {
    try {
      // Firestore không hỗ trợ full-text search, dùng prefix search
      QuerySnapshot snapshot = await _db
          .collection('products')
          .where('name', isGreaterThanOrEqualTo: query)
          .where('name', isLessThan: query + 'z')
          .where('isActive', isEqualTo: true)
          .limit(20)
          .get();

      return snapshot.docs
          .map((doc) => Product.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error searching products: $e');
    }
  }

  // ==================== CART ====================

  /// Lấy danh sách items trong giỏ hàng
  Future<List<CartItem>> getCartItems(String userId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('carts')
          .doc(userId)
          .collection('items')
          .orderBy('addedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => CartItem.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error fetching cart items: $e');
    }
  }

  /// Thêm sản phẩm vào giỏ hàng
  Future<void> addToCart(
    String userId,
    String productId,
    String productName,
    String productImage,
    int price,
    int quantity,
  ) async {
    try {
      String itemId = _db.collection('carts').doc().id;

      // Kiểm tra item đã tồn tại chưa
      QuerySnapshot existingItem = await _db
          .collection('carts')
          .doc(userId)
          .collection('items')
          .where('productId', isEqualTo: productId)
          .get();

      if (existingItem.docs.isNotEmpty) {
        // Cập nhật số lượng nếu đã tồn tại
        String existingItemId = existingItem.docs.first.id;
        int currentQty = existingItem.docs.first['quantity'];

        await updateCartItem(
          userId,
          existingItemId,
          currentQty + quantity,
        );
      } else {
        // Thêm item mới
        await _db
            .collection('carts')
            .doc(userId)
            .collection('items')
            .doc(itemId)
            .set({
          'itemId': itemId,
          'productId': productId,
          'productName': productName,
          'productImage': productImage,
          'price': price,
          'quantity': quantity,
          'subtotal': price * quantity,
          'addedAt': FieldValue.serverTimestamp(),
        });
      }

      // Cập nhật totals
      await _updateCartTotals(userId);
    } catch (e) {
      throw Exception('Error adding to cart: $e');
    }
  }

  /// Cập nhật số lượng item trong giỏ
  Future<void> updateCartItem(
    String userId,
    String itemId,
    int newQuantity,
  ) async {
    try {
      if (newQuantity <= 0) {
        // Xóa item nếu số lượng <= 0
        await _db
            .collection('carts')
            .doc(userId)
            .collection('items')
            .doc(itemId)
            .delete();
      } else {
        // Lấy thông tin item để tính subtotal
        DocumentSnapshot itemDoc = await _db
            .collection('carts')
            .doc(userId)
            .collection('items')
            .doc(itemId)
            .get();

        int price = itemDoc['price'];

        await _db
            .collection('carts')
            .doc(userId)
            .collection('items')
            .doc(itemId)
            .update({
          'quantity': newQuantity,
          'subtotal': price * newQuantity,
        });
      }

      // Cập nhật totals
      await _updateCartTotals(userId);
    } catch (e) {
      throw Exception('Error updating cart item: $e');
    }
  }

  /// Xóa item từ giỏ hàng
  Future<void> removeFromCart(String userId, String itemId) async {
    try {
      await _db
          .collection('carts')
          .doc(userId)
          .collection('items')
          .doc(itemId)
          .delete();

      await _updateCartTotals(userId);
    } catch (e) {
      throw Exception('Error removing from cart: $e');
    }
  }

  /// Clear toàn bộ giỏ hàng
  Future<void> clearCart(String userId) async {
    try {
      QuerySnapshot items = await _db
          .collection('carts')
          .doc(userId)
          .collection('items')
          .get();

      for (DocumentSnapshot doc in items.docs) {
        await doc.reference.delete();
      }

      await _updateCartTotals(userId);
    } catch (e) {
      throw Exception('Error clearing cart: $e');
    }
  }

  /// Helper: Cập nhật tổng giỏ hàng
  Future<void> _updateCartTotals(String userId) async {
    try {
      QuerySnapshot items = await _db
          .collection('carts')
          .doc(userId)
          .collection('items')
          .get();

      int totalItems = items.docs.length;
      int totalPrice = 0;

      for (DocumentSnapshot doc in items.docs) {
        totalPrice += (doc['subtotal'] as int? ?? 0);
      }

      await _db.collection('carts').doc(userId).set(
        {
          'userId': userId,
          'totalItems': totalItems,
          'totalPrice': totalPrice,
          'updatedAt': FieldValue.serverTimestamp(),
          'isActive': true,
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      throw Exception('Error updating cart totals: $e');
    }
  }

  // ==================== ORDERS ====================

  /// Lấy danh sách đơn hàng của user
  Future<List<order_model.Order>> getUserOrders(String userId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('orders')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => order_model.Order.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error fetching orders: $e');
    }
  }

  /// Lấy đơn hàng theo trạng thái
  Future<List<order_model.Order>> getOrdersByStatus(
    String userId,
    List<String> statuses,
  ) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('orders')
          .where('userId', isEqualTo: userId)
          .where('orderStatus', whereIn: statuses)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => order_model.Order.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error fetching orders by status: $e');
    }
  }

  /// Lấy chi tiết đơn hàng
  Future<order_model.Order?> getOrder(String orderId) async {
    try {
      DocumentSnapshot doc =
          await _db.collection('orders').doc(orderId).get();

      if (!doc.exists) return null;

      return order_model.Order.fromFirestore(doc);
    } catch (e) {
      throw Exception('Error fetching order: $e');
    }
  }

  /// Tạo đơn hàng từ giỏ hàng
  Future<String> createOrder(
    String userId,
    String userName,
    String userEmail,
    String userPhone,
    Map<String, dynamic> shippingAddress,
    String paymentMethod,
    int shippingFee,
  ) async {
    try {
      // Lấy thông tin từ giỏ hàng
      DocumentSnapshot cartDoc =
          await _db.collection('carts').doc(userId).get();
      
      if (!cartDoc.exists) {
        throw Exception('Cart not found');
      }

      int totalItems = cartDoc['totalItems'];
      int subtotal = cartDoc['totalPrice'];
      int taxFee = (subtotal * 0.1).toInt(); // 10% tax
      int totalAmount = subtotal + shippingFee + taxFee;

      // Tạo order document
      String orderId = 'ORD-${DateTime.now().millisecondsSinceEpoch}';

      await _db.collection('orders').doc(orderId).set({
        'orderId': orderId,
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'userPhone': userPhone,
        'shippingAddress': shippingAddress,
        'orderStatus': 'pending',
        'paymentStatus': 'unpaid',
        'paymentMethod': paymentMethod,
        'totalItems': totalItems,
        'subtotal': subtotal,
        'shippingFee': shippingFee,
        'taxFee': taxFee,
        'discount': 0,
        'totalAmount': totalAmount,
        'notes': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Copy items từ cart sang order
      QuerySnapshot cartItems = await _db
          .collection('carts')
          .doc(userId)
          .collection('items')
          .get();

      for (DocumentSnapshot item in cartItems.docs) {
        await _db
            .collection('orders')
            .doc(orderId)
            .collection('items')
            .doc(item.id)
            .set(item.data() as Map<String, dynamic>);
      }

      // Clear giỏ hàng
      await clearCart(userId);

      // Tạo notification
      await _createNotification(
        userId,
        'Đơn hàng của bạn được tạo thành công',
        'Đơn hàng $orderId đã được tạo. Chúng tôi sẽ xác nhận sớm.',
        'order_update',
        orderId,
      );

      return orderId;
    } catch (e) {
      throw Exception('Error creating order: $e');
    }
  }

  /// Cập nhật trạng thái đơn hàng
  Future<void> updateOrderStatus(
    String orderId,
    String newStatus,
  ) async {
    try {
      // Get order info
      DocumentSnapshot orderDoc =
          await _db.collection('orders').doc(orderId).get();
      String userId = orderDoc['userId'];

      Map<String, dynamic> updateData = {
        'orderStatus': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Add timestamp cho trạng thái cụ thể
      if (newStatus == 'confirmed') {
        updateData['confirmedAt'] = FieldValue.serverTimestamp();
      } else if (newStatus == 'shipped') {
        updateData['shippedAt'] = FieldValue.serverTimestamp();
      } else if (newStatus == 'delivered') {
        updateData['deliveredAt'] = FieldValue.serverTimestamp();
      }

      await _db.collection('orders').doc(orderId).update(updateData);

      // Tạo notification tương ứng
      String title = '';
      String body = '';

      switch (newStatus) {
        case 'confirmed':
          title = 'Đơn hàng được xác nhận';
          body = 'Đơn hàng $orderId của bạn đã được xác nhận.';
          break;
        case 'shipped':
          title = 'Đơn hàng đang được giao';
          body = 'Đơn hàng $orderId đang trên đường giao đến bạn.';
          break;
        case 'delivered':
          title = 'Giao hàng thành công';
          body = 'Đơn hàng $orderId đã giao thành công.';
          break;
        case 'cancelled':
          title = 'Đơn hàng bị hủy';
          body = 'Đơn hàng $orderId đã bị hủy.';
          break;
      }

      if (title.isNotEmpty) {
        await _createNotification(
          userId,
          title,
          body,
          'order_update',
          orderId,
        );
      }
    } catch (e) {
      throw Exception('Error updating order status: $e');
    }
  }

  // ==================== NOTIFICATIONS ====================

  /// Lấy danh sách thông báo của user
  Future<List<AppNotification>> getUserNotifications(String userId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      return snapshot.docs
          .map((doc) => AppNotification.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error fetching notifications: $e');
    }
  }

  /// Lấy thông báo chưa đọc
  Future<List<AppNotification>> getUnreadNotifications(String userId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => AppNotification.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error fetching unread notifications: $e');
    }
  }

  /// Đánh dấu thông báo là đã đọc
  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _db.collection('notifications').doc(notificationId).update({
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error marking notification as read: $e');
    }
  }

  /// Helper: Tạo thông báo
  Future<void> _createNotification(
    String userId,
    String title,
    String body,
    String type,
    String? relatedOrderId, [
    String? imageUrl,
  ]) async {
    try {
      String notificationId = _db.collection('notifications').doc().id;

      await _db.collection('notifications').doc(notificationId).set({
        'notificationId': notificationId,
        'userId': userId,
        'title': title,
        'body': body,
        'type': type,
        'relatedOrderId': relatedOrderId,
        'imageUrl': imageUrl,
        'actionUrl': '/orders/$relatedOrderId',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error creating notification: $e');
    }
  }

  // ==================== CHAT & MESSAGES ====================

  /// Lấy danh sách chats của user
  Future<List<dynamic>> getUserChats(String userId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('chats')
          .where('customerId', isEqualTo: userId)
          .orderBy('lastMessageTime', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw Exception('Error fetching chats: $e');
    }
  }

  /// Lấy messages của một chat
  Future<List<Message>> getChatMessages(
    String chatId, {
    int limit = 20,
  }) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => Message.fromFirestore(doc))
          .toList()
          .reversed
          .toList();
    } catch (e) {
      throw Exception('Error fetching messages: $e');
    }
  }

  /// Gửi tin nhắn
  Future<void> sendMessage(
    String chatId,
    String userId,
    String userName,
    String text,
  ) async {
    try {
      String messageId = _db.collection('messages').doc().id;

      await _db
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .set({
        'messageId': messageId,
        'senderId': userId,
        'senderName': userName,
        'text': text,
        'attachments': [],
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Cập nhật lastMessage trong chats
      await _db.collection('chats').doc(chatId).update({
        'lastMessage': text,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unreadCount': FieldValue.increment(1),
      });
    } catch (e) {
      throw Exception('Error sending message: $e');
    }
  }

  /// Real-time listener cho messages
  Stream<QuerySnapshot> getMessagesStream(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots();
  }

  // ==================== STORES ====================

  /// Lấy tất cả cửa hàng
  Future<List<dynamic>> getAllStores() async {
    try {
      QuerySnapshot snapshot =
          await _db.collection('stores').where('isOpen', isEqualTo: true).get();

      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw Exception('Error fetching stores: $e');
    }
  }

  /// Tìm cửa hàng gần nhất (dùng Geopoint)
  Future<List<dynamic>> getNearestStores(double latitude, double longitude,
      {double radiusInKm = 10}) async {
    try {
      QuerySnapshot snapshot = await _db.collection('stores').get();

      List<dynamic> nearestStores = [];

      for (DocumentSnapshot doc in snapshot.docs) {
        GeoPoint location = doc['location'];
        double distance = _calculateDistance(
          latitude,
          longitude,
          location.latitude,
          location.longitude,
        );

        if (distance <= radiusInKm) {
          nearestStores.add({
            ...doc.data() as Map<String, dynamic>,
            'distance': distance,
          });
        }
      }

      // Sort by distance
      nearestStores.sort((a, b) => (a['distance'] as double)
          .compareTo(b['distance'] as double));

      return nearestStores;
    } catch (e) {
      throw Exception('Error fetching nearest stores: $e');
    }
  }

  /// Helper: Tính khoảng cách giữa hai điểm GPS (Haversine formula)
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadiusKm = 6371;

    double dLat = _degreesToRadians(lat2 - lat1);
    double dLon = _degreesToRadians(lon2 - lon1);

    double a = (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_degreesToRadians(lat1)) *
            cos(_degreesToRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    double c = 2 * asin(sqrt(a));

    return earthRadiusKm * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * (3.14159265359 / 180);
  }
}

// ==================== REAL-TIME LISTENERS ====================

/// Listen real-time cho cart items
Stream<QuerySnapshot> listenToCartItems(String userId) {
  return FirebaseFirestore.instance
      .collection('carts')
      .doc(userId)
      .collection('items')
      .snapshots();
}

/// Listen real-time cho notifications
Stream<QuerySnapshot> listenToNotifications(String userId) {
  return FirebaseFirestore.instance
      .collection('notifications')
      .where('userId', isEqualTo: userId)
      .orderBy('createdAt', descending: true)
      .snapshots();
}

/// Listen real-time cho messages
Stream<QuerySnapshot> listenToMessages(String chatId) {
  return FirebaseFirestore.instance
      .collection('chats')
      .doc(chatId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .snapshots();
}
