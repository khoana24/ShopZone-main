import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/payment.dart';

class PaymentService {
  final String _backendUrl = 'https://api.shopzone.com';
  final String? _accessToken;

  PaymentService({String? accessToken}) : _accessToken = accessToken;

  /// Generate QR Code for bank transfer
  Future<QRPaymentData> generateQRCode({
    required String orderId,
    required double amount,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_backendUrl/api/payment/generate-qr'),
        headers: {
          'Content-Type': 'application/json',
          if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({'orderId': orderId, 'amount': amount}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return QRPaymentData.fromJson(data['data']);
      } else {
        throw Exception('Failed to generate QR code: ${response.statusCode}');
      }
    } catch (e) {
      print('Error generating QR code: $e');
      rethrow;
    }
  }

  /// Upload payment receipt/proof
  Future<Map<String, dynamic>> uploadPaymentReceipt({
    required String orderId,
    required String imagePath,
    required String transferMethod, // 'qr' or 'manual'
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_backendUrl/api/payment/upload-receipt'),
      );

      if (_accessToken != null) {
        request.headers['Authorization'] = 'Bearer $_accessToken';
      }

      request.fields['orderId'] = orderId;
      request.fields['transferMethod'] = transferMethod;

      // Add image file
      request.files.add(
        await http.MultipartFile.fromPath('receipt', imagePath),
      );

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        return jsonDecode(responseBody);
      } else {
        throw Exception('Failed to upload receipt: ${response.statusCode}');
      }
    } catch (e) {
      print('Error uploading receipt: $e');
      rethrow;
    }
  }

  /// Confirm manual bank transfer (user-initiated)
  Future<Map<String, dynamic>> confirmManualTransfer({
    required String orderId,
    required String bankName,
    required String transferDate,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_backendUrl/api/payment/confirm-manual-transfer'),
        headers: {
          'Content-Type': 'application/json',
          if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({
          'orderId': orderId,
          'bankName': bankName,
          'transferDate': transferDate,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to confirm transfer: ${response.statusCode}');
      }
    } catch (e) {
      print('Error confirming transfer: $e');
      rethrow;
    }
  }

  /// Get bank information from backend
  Future<BankInfo> getBankInfo() async {
    try {
      final response = await http.get(
        Uri.parse('$_backendUrl/api/payment/bank-info'),
        headers: {
          if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return BankInfo(
          bankCode: data['data']['bankCode'] ?? '',
          bankName: data['data']['bankName'] ?? '',
          accountNumber: data['data']['accountNumber'] ?? '',
          accountName: data['data']['accountName'] ?? '',
        );
      } else {
        throw Exception('Failed to fetch bank info: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching bank info: $e');
      rethrow;
    }
  }

  /// Get payment status
  Future<Map<String, dynamic>> getPaymentStatus(String orderId) async {
    try {
      final response = await http.get(
        Uri.parse('$_backendUrl/api/payment/status/$orderId'),
        headers: {
          if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'];
      } else {
        throw Exception('Failed to get payment status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting payment status: $e');
      rethrow;
    }
  }

  /// Get payment history for an order
  Future<List<Map<String, dynamic>>> getPaymentHistory(String orderId) async {
    try {
      final response = await http.get(
        Uri.parse('$_backendUrl/api/payment/history/$orderId'),
        headers: {
          if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      } else {
        throw Exception(
          'Failed to fetch payment history: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error fetching payment history: $e');
      rethrow;
    }
  }

  /// Verify payment (admin only)
  Future<Map<String, dynamic>> verifyPayment({
    required String paymentId,
    required String action, // 'approve' or 'reject'
    required String notes,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_backendUrl/api/payment/admin/verify'),
        headers: {
          'Content-Type': 'application/json',
          if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({
          'paymentId': paymentId,
          'action': action,
          'notes': notes,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to verify payment: ${response.statusCode}');
      }
    } catch (e) {
      print('Error verifying payment: $e');
      rethrow;
    }
  }
}
