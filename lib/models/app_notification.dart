import 'package:cloud_firestore/cloud_firestore.dart';

/// Notification model for the notifications screen
class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type; // 'order', 'promo', 'system'
  final bool isRead;
  final DateTime createdAt;
  final String? orderId; // Optional reference to an order

  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.isRead = false,
    this.orderId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Create AppNotification from Firestore document
  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppNotification(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      type: data['type'] ?? 'system',
      isRead: data['isRead'] ?? false,
      orderId: data['orderId'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert AppNotification to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'body': body,
      'type': type,
      'isRead': isRead,
      'orderId': orderId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
