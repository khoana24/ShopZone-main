import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';
import '../models/cart_item.dart';
import '../models/order.dart' as app_order;
import '../models/message.dart';
import '../models/app_notification.dart';
import '../utils/constants.dart';
import '../models/app_user.dart';
import '../models/payment.dart';

/// Service for all Firestore CRUD operations
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ==================== PRODUCTS ====================

  /// Get all products as a stream
  Stream<List<Product>> getProducts() {
    return _db
        .collection(AppConstants.productsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList());
  }

  /// Get products by category
  Stream<List<Product>> getProductsByCategory(String category) {
    if (category == 'All') return getProducts();
    return _db
        .collection(AppConstants.productsCollection)
        .where('category', isEqualTo: category)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList());
  }

  Future<void> updateUserProfile(AppUser user) async {
    await _db.collection('users').doc(user.uid).set(
      user.toFirestore(),
      SetOptions(merge: true),
    );
  }

  /// Lấy thông tin user profile từ Firestore bằng UID
  Future<DocumentSnapshot> getUserProfile(String uid) async {
    return await _db.collection('users').doc(uid).get();
  }

  /// Get a single product by ID
  Future<Product?> getProduct(String productId) async {
    final doc = await _db
        .collection(AppConstants.productsCollection)
        .doc(productId)
        .get();
    if (doc.exists) {
      return Product.fromFirestore(doc);
    }
    return null;
  }

  /// Search products by name
  Stream<List<Product>> searchProducts(String query) {
    final lowerQuery = query.toLowerCase();
    return _db
        .collection(AppConstants.productsCollection)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .where((product) =>
                product.name.toLowerCase().contains(lowerQuery) ||
                product.description.toLowerCase().contains(lowerQuery))
            .toList());
  }

  // ==================== CART ====================

  /// Get cart items for a user
  Stream<List<CartItem>> getCartItems(String userId) {
    return _db
        .collection(AppConstants.cartsCollection)
        .doc(userId)
        .collection(AppConstants.cartItemsSubcollection)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => CartItem.fromFirestore(doc)).toList());
  }

  /// Add item to cart (or update quantity if exists)
  Future<void> addToCart(String userId, CartItem item) async {
    final cartRef = _db
        .collection(AppConstants.cartsCollection)
        .doc(userId)
        .collection(AppConstants.cartItemsSubcollection);

    // Check if product already in cart
    final existing = await cartRef
        .where('productId', isEqualTo: item.productId)
        .get();

    if (existing.docs.isNotEmpty) {
      // Update quantity
      final doc = existing.docs.first;
      final currentQty = doc.data()['quantity'] ?? 1;
      await doc.reference.update({'quantity': currentQty + item.quantity});
    } else {
      // Add new item
      await cartRef.add(item.toFirestore());
    }
  }

  /// Update cart item quantity
  Future<void> updateCartQuantity(
      String userId, String cartItemId, int quantity) async {
    if (quantity <= 0) {
      await removeFromCart(userId, cartItemId);
      return;
    }
    await _db
        .collection(AppConstants.cartsCollection)
        .doc(userId)
        .collection(AppConstants.cartItemsSubcollection)
        .doc(cartItemId)
        .update({'quantity': quantity});
  }

  /// Remove item from cart
  Future<void> removeFromCart(String userId, String cartItemId) async {
    await _db
        .collection(AppConstants.cartsCollection)
        .doc(userId)
        .collection(AppConstants.cartItemsSubcollection)
        .doc(cartItemId)
        .delete();
  }

  /// Clear entire cart
  Future<void> clearCart(String userId) async {
    final cartItems = await _db
        .collection(AppConstants.cartsCollection)
        .doc(userId)
        .collection(AppConstants.cartItemsSubcollection)
        .get();

    final batch = _db.batch();
    for (final doc in cartItems.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // ==================== ORDERS ====================

  /// Place a new order
  Future<String> placeOrder(app_order.Order order) async {
    final docRef = await _db
        .collection(AppConstants.ordersCollection)
        .add(order.toFirestore());
    return docRef.id;
  }

  /// Get orders for a user
  Stream<List<app_order.Order>> getUserOrders(String userId) {
    return _db
        .collection(AppConstants.ordersCollection)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final orders = snapshot.docs
          .map((doc) => app_order.Order.fromFirestore(doc))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    });
  }
  // ==================== PAYMENTS ====================

  /// Tạo mới một bản ghi giao dịch thanh toán độc lập
  Future<void> createPaymentRecord(Payment payment) async {
    await _db
        .collection('payments')
        .doc(payment.id)
        .set(payment.toFirestore());
  }

  // ==================== CHAT / MESSAGING ====================

  /// Get or create a chat between user and support
  Future<String> getOrCreateChat(String userId) async {
    final chatId = '${userId}_support';
    final chatDoc =
        await _db.collection(AppConstants.chatsCollection).doc(chatId).get();

    if (!chatDoc.exists) {
      await _db.collection(AppConstants.chatsCollection).doc(chatId).set({
        'participants': [userId, AppConstants.supportUserId],
        'lastMessage': '',
        'lastMessageTime': Timestamp.now(),
        'createdAt': Timestamp.now(),
      });
    }
    return chatId;
  }

  /// Get messages for a chat
  Stream<List<Message>> getMessages(String chatId) {
    return _db
        .collection(AppConstants.chatsCollection)
        .doc(chatId)
        .collection(AppConstants.messagesSubcollection)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Message.fromFirestore(doc)).toList());
  }

  /// Send a message
  Future<void> sendMessage(String chatId, Message message) async {
    await _db
        .collection(AppConstants.chatsCollection)
        .doc(chatId)
        .collection(AppConstants.messagesSubcollection)
        .add(message.toFirestore());

    // Update last message in chat document
    await _db.collection(AppConstants.chatsCollection).doc(chatId).update({
      'lastMessage': message.text,
      'lastMessageTime': Timestamp.fromDate(message.timestamp),
    });
  }

  // ==================== NOTIFICATIONS ====================

  /// Get notifications for a user
  Stream<List<AppNotification>> getNotifications(String userId) {
    return _db
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final notifications = snapshot.docs
          .map((doc) => AppNotification.fromFirestore(doc))
          .toList();
      notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return notifications;
    });
  }

  /// Create a notification
  Future<void> createNotification(AppNotification notification) async {
    await _db
        .collection(AppConstants.notificationsCollection)
        .add(notification.toFirestore());
  }

  /// Mark notification as read
  Future<void> markNotificationRead(String notificationId) async {
    await _db
        .collection(AppConstants.notificationsCollection)
        .doc(notificationId)
        .update({'isRead': true});
  }

  /// Mark all notifications as read
  Future<void> markAllNotificationsRead(String userId) async {
    final notifications = await _db
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = _db.batch();
    for (final doc in notifications.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // ==================== ADMIN QUERIES ====================

  /// Lấy luồng real-time danh sách các thanh toán đang chờ xác nhận
  Stream<List<Payment>> getPendingPayments() {
    return _db
        .collection('payments')
        .where('status', isEqualTo: PaymentStatus.pending_verification.toString().split('.').last)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Payment.fromFirestore(doc))
            .toList());
  }

  /// Lấy tổng doanh thu từ các thanh toán đã xác nhận
  Future<double> getTotalRevenue() async {
    final snapshot = await _db
        .collection('payments')
        .where('status', isEqualTo: PaymentStatus.verified.toString().split('.').last)
        .get();

    double total = 0;
    for (var doc in snapshot.docs) {
      total += (doc.data()['amount'] ?? 0).toDouble();
    }
    return total;
  }

  /// Duyệt thanh toán: Chuyển Payment -> verified và Order -> Processing
  Future<void> verifyPaymentAndOrder(String paymentId, String orderId) async {
    final batch = _db.batch();

    // 1. Cập nhật trạng thái Payment sang verified
    final paymentRef = _db.collection('payments').doc(paymentId);
    batch.update(paymentRef, {
      'status': PaymentStatus.verified.toString().split('.').last,
      'updatedAt': Timestamp.now(),
    });

    // 2. Cập nhật trạng thái Order gốc sang Processing
    final orderRef = _db.collection('orders').doc(orderId);
    batch.update(orderRef, {
      'status': 'Processing',
    });

    // 3. Gửi thông báo đẩy cho khách hàng biết đơn đã được duyệt
    // Lấy userId từ order trước
    final orderDoc = await orderRef.get();
    if (orderDoc.exists) {
      final userId = orderDoc.data()?['userId'];
      if (userId != null) {
        final notifRef = _db.collection('notifications').doc();
        batch.set(notifRef, {
          'userId': userId,
          'title': 'Thanh toán thành công! ✅',
          'body': 'Giao dịch cho đơn hàng #${orderId.substring(0, 8)} đã được xác nhận. Đơn hàng đang được chuẩn bị.',
          'type': 'order',
          'isRead': false,
          'createdAt': Timestamp.now(),
          'orderId': orderId,
        });
      }
    }

    await batch.commit();
  }

  /// Từ chối thanh toán
  Future<void> rejectPayment(String paymentId, String orderId, String reason) async {
    final batch = _db.batch();
    
    batch.update(_db.collection('payments').doc(paymentId), {
      'status': PaymentStatus.failed.toString().split('.').last,
      'updatedAt': Timestamp.now(),
    });

    // Báo đơn hàng bị tạm giữ hoặc hủy
    batch.update(_db.collection('orders').doc(orderId), {
      'status': 'Payment Failed',
    });

    await batch.commit();
  }

  // ==================== SEED DATA ====================

  /// Add a product (used for seeding)
  Future<void> addProduct(Product product) async {
    await _db
        .collection(AppConstants.productsCollection)
        .doc(product.id)
        .set(product.toFirestore());
  }
}