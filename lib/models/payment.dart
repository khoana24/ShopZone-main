// lib/models/payment.dart
// Complete Payment Model for ShopZone

import 'package:cloud_firestore/cloud_firestore.dart';

/// Payment Status Enum
enum PaymentStatus {
  pending,
  pending_verification,
  verified,
  failed,
  cancelled
}

/// Payment Method Enum
enum PaymentMethod {
  bank_transfer,
  bank_transfer_qr,
  bank_transfer_manual,
  stripe,
  paypal
}

/// Bank Information Model
class BankInfo {
  final String bankCode;
  final String bankName;
  final String accountNumber;
  final String accountName;

  BankInfo({
    required this.bankCode,
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
  });

  factory BankInfo.fromJson(Map<String, dynamic> json) {
    return BankInfo(
      bankCode: json['bankCode'] ?? '',
      bankName: json['bankName'] ?? '',
      accountNumber: json['accountNumber'] ?? '',
      accountName: json['accountName'] ?? '',
    );
  }

  factory BankInfo.fromFirestore(Map<String, dynamic> data) {
    return BankInfo.fromJson(data);
  }

  Map<String, dynamic> toJson() {
    return {
      'bankCode': bankCode,
      'bankName': bankName,
      'accountNumber': accountNumber,
      'accountName': accountName,
    };
  }

  Map<String, dynamic> toFirestore() => toJson();
}

/// QR Payment Data Model
class QRPaymentData {
  final String qrCode;              // Base64 or image URL
  final BankInfo bankInfo;
  final double amount;
  final String description;        // Transfer content/reference
  final DateTime expiresAt;

  QRPaymentData({
    required this.qrCode,
    required this.bankInfo,
    required this.amount,
    required this.description,
    required this.expiresAt,
  });

  factory QRPaymentData.fromJson(Map<String, dynamic> json) {
    return QRPaymentData(
      qrCode: json['qrCode'] ?? '',
      bankInfo: BankInfo.fromJson(json['bankInfo'] ?? {}),
      amount: (json['amount'] ?? 0).toDouble(),
      description: json['description'] ?? '',
      expiresAt: json['expiresAt'] is String
          ? DateTime.parse(json['expiresAt'])
          : json['expiresAt'] ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'qrCode': qrCode,
      'bankInfo': bankInfo.toJson(),
      'amount': amount,
      'description': description,
      'expiresAt': expiresAt.toIso8601String(),
    };
  }
}

/// Complete Payment Model
class Payment {
  final String id;
  final String orderId;
  final String userId;
  final double amount;
  final PaymentMethod method;
  final PaymentStatus status;
  
  // Bank Transfer Fields
  final BankInfo? bankInfo;
  final String? qrCode;                    // Base64 or URL
  final String? receiptUrl;                // Uploaded receipt image
  final String? description;               // Transfer content
  final String? bankName;                  // For manual transfer
  final DateTime? transferDate;            // When user transferred
  
  // Webhook Fields
  final Map<String, dynamic>? webhookData;
  final String? transactionId;             // From payment gateway
  
  // Verification
  final DateTime? uploadedAt;
  final DateTime? confirmedAt;
  final DateTime? verifiedAt;
  final String? verifiedBy;                // Admin ID
  final String? notes;                     // Admin notes
  
  // Timestamps
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? expiresAt;               // QR code expiry

  Payment({
    required this.id,
    required this.orderId,
    required this.userId,
    required this.amount,
    required this.method,
    this.status = PaymentStatus.pending,
    this.bankInfo,
    this.qrCode,
    this.receiptUrl,
    this.description,
    this.bankName,
    this.transferDate,
    this.webhookData,
    this.transactionId,
    this.uploadedAt,
    this.confirmedAt,
    this.verifiedAt,
    this.verifiedBy,
    this.notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.expiresAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Create from Firestore document
  factory Payment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    PaymentStatus parseStatus(String? status) {
      switch (status) {
        case 'pending':
          return PaymentStatus.pending;
        case 'pending_verification':
          return PaymentStatus.pending_verification;
        case 'verified':
          return PaymentStatus.verified;
        case 'failed':
          return PaymentStatus.failed;
        case 'cancelled':
          return PaymentStatus.cancelled;
        default:
          return PaymentStatus.pending;
      }
    }

    PaymentMethod parseMethod(String? method) {
      switch (method) {
        case 'bank_transfer':
          return PaymentMethod.bank_transfer;
        case 'bank_transfer_qr':
          return PaymentMethod.bank_transfer_qr;
        case 'bank_transfer_manual':
          return PaymentMethod.bank_transfer_manual;
        case 'stripe':
          return PaymentMethod.stripe;
        case 'paypal':
          return PaymentMethod.paypal;
        default:
          return PaymentMethod.bank_transfer;
      }
    }

    return Payment(
      id: doc.id,
      orderId: data['orderId'] ?? '',
      userId: data['userId'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      method: parseMethod(data['method']),
      status: parseStatus(data['status']),
      bankInfo: data['bankInfo'] != null 
          ? BankInfo.fromFirestore(data['bankInfo']) 
          : null,
      qrCode: data['qrCode'],
      receiptUrl: data['receiptUrl'],
      description: data['description'],
      bankName: data['bankName'],
      transferDate: data['transferDate'] is Timestamp
          ? (data['transferDate'] as Timestamp).toDate()
          : null,
      webhookData: data['webhookData'],
      transactionId: data['transactionId'],
      uploadedAt: data['uploadedAt'] is Timestamp
          ? (data['uploadedAt'] as Timestamp).toDate()
          : null,
      confirmedAt: data['confirmedAt'] is Timestamp
          ? (data['confirmedAt'] as Timestamp).toDate()
          : null,
      verifiedAt: data['verifiedAt'] is Timestamp
          ? (data['verifiedAt'] as Timestamp).toDate()
          : null,
      verifiedBy: data['verifiedBy'],
      notes: data['notes'],
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
      expiresAt: data['expiresAt'] is Timestamp
          ? (data['expiresAt'] as Timestamp).toDate()
          : null,
    );
  }

  /// Create from JSON (API response)
  factory Payment.fromJson(Map<String, dynamic> json) {
    final statusStr = json['status'] ?? 'pending';
    final methodStr = json['method'] ?? 'bank_transfer';

    return Payment(
      id: json['id'] ?? '',
      orderId: json['orderId'] ?? '',
      userId: json['userId'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      method: PaymentMethod.values.firstWhere(
        (e) => e.toString().split('.').last == methodStr,
        orElse: () => PaymentMethod.bank_transfer,
      ),
      status: PaymentStatus.values.firstWhere(
        (e) => e.toString().split('.').last == statusStr,
        orElse: () => PaymentStatus.pending,
      ),
      bankInfo: json['bankInfo'] != null
          ? BankInfo.fromJson(json['bankInfo'])
          : null,
      qrCode: json['qrCode'],
      receiptUrl: json['receiptUrl'],
      description: json['description'],
      bankName: json['bankName'],
      transferDate: json['transferDate'] is String
          ? DateTime.parse(json['transferDate'])
          : null,
      webhookData: json['webhookData'],
      transactionId: json['transactionId'],
      verifiedAt: json['verifiedAt'] is String
          ? DateTime.parse(json['verifiedAt'])
          : null,
      notes: json['notes'],
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'orderId': orderId,
      'userId': userId,
      'amount': amount,
      'method': method.toString().split('.').last,
      'status': status.toString().split('.').last,
      'bankInfo': bankInfo?.toFirestore(),
      'qrCode': qrCode,
      'receiptUrl': receiptUrl,
      'description': description,
      'bankName': bankName,
      'transferDate': transferDate != null ? Timestamp.fromDate(transferDate!) : null,
      'webhookData': webhookData,
      'transactionId': transactionId,
      'uploadedAt': uploadedAt != null ? Timestamp.fromDate(uploadedAt!) : null,
      'confirmedAt': confirmedAt != null ? Timestamp.fromDate(confirmedAt!) : null,
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'verifiedBy': verifiedBy,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
    };
  }

  /// Convert to JSON (for API)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'userId': userId,
      'amount': amount,
      'method': method.toString().split('.').last,
      'status': status.toString().split('.').last,
      'bankInfo': bankInfo?.toJson(),
      'qrCode': qrCode,
      'receiptUrl': receiptUrl,
      'description': description,
      'transactionId': transactionId,
      'verifiedAt': verifiedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Check if payment is confirmed
  bool get isConfirmed => status == PaymentStatus.verified;

  /// Check if payment is pending manual verification
  bool get isPendingVerification => status == PaymentStatus.pending_verification;

  /// Check if QR code has expired
  bool get isQRExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  /// Get status display text
  String getStatusDisplayText() {
    switch (status) {
      case PaymentStatus.pending:
        return 'Đang chờ thanh toán';
      case PaymentStatus.pending_verification:
        return 'Chờ xác nhận từ admin';
      case PaymentStatus.verified:
        return 'Đã xác nhận';
      case PaymentStatus.failed:
        return 'Thất bại';
      case PaymentStatus.cancelled:
        return 'Đã hủy';
    }
  }

  /// Get method display text
  String getMethodDisplayText() {
    switch (method) {
      case PaymentMethod.bank_transfer:
        return 'Chuyển khoản ngân hàng';
      case PaymentMethod.bank_transfer_qr:
        return 'Mã QR chuyển khoản';
      case PaymentMethod.bank_transfer_manual:
        return 'Chuyển khoản thủ công';
      case PaymentMethod.stripe:
        return 'Stripe';
      case PaymentMethod.paypal:
        return 'PayPal';
    }
  }

  @override
  String toString() {
    return 'Payment(id: $id, orderId: $orderId, amount: $amount, status: $status)';
  }
}
