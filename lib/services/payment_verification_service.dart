import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class PaymentVerificationService {
  final String _backendUrl = 'https://api.shopzone.com';
  final String? _accessToken;
  static const int _pollIntervalSeconds = 5;
  static const int _maxPollAttempts = 120; // Poll for 10 minutes

  PaymentVerificationService({String? accessToken})
    : _accessToken = accessToken;

  /// Polling: Check payment status periodically (fallback method)
  Future<Map<String, dynamic>> checkPaymentStatus({
    required String orderId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$_backendUrl/api/payment/status/$orderId'),
        headers: {
          if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
          'Failed to check payment status: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error checking payment status: $e');
      rethrow;
    }
  }

  /// WebSocket: Real-time payment status updates via polling
  /// Returns stream of payment status updates
  Stream<Map<String, dynamic>> listenToPaymentUpdates({
    required String orderId,
  }) async* {
    int attempts = 0;

    while (attempts < _maxPollAttempts) {
      try {
        final status = await checkPaymentStatus(orderId: orderId);

        yield status;

        // Stop polling if payment confirmed or rejected
        if (status['data'] != null) {
          final paymentStatus = status['data']['status'] ?? 'pending';
          if (paymentStatus == 'verified' ||
              paymentStatus == 'confirmed' ||
              paymentStatus == 'failed' ||
              paymentStatus == 'rejected') {
            break;
          }
        }

        // Wait before next check
        await Future.delayed(Duration(seconds: _pollIntervalSeconds));
        attempts++;
      } catch (e) {
        print('Error in payment stream: $e');
        // Still continue polling on error
        await Future.delayed(Duration(seconds: _pollIntervalSeconds));
        attempts++;
      }
    }
  }

  /// Alternative: Use Firebase Realtime Database for true real-time updates
  /// Uncomment and configure if using Firebase
  /*
  Stream<Map<String, dynamic>> listenToPaymentUpdatesRealtime({
    required String orderId,
  }) {
    return FirebaseDatabase.instance
        .ref('payments/$orderId')
        .onValue
        .map((event) {
          if (event.snapshot.exists) {
            return Map<String, dynamic>.from(
              event.snapshot.value as Map
            );
          }
          return {};
        });
  }
  */

  /// Get payment history for an order
  Future<List<Map<String, dynamic>>> getPaymentHistory({
    required String orderId,
  }) async {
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

  /// Get payment status with caching
  final Map<String, Map<String, dynamic>> _statusCache = {};
  final Map<String, DateTime> _cacheTimestamps = {};
  static const int _cacheDurationSeconds = 3;

  Future<Map<String, dynamic>> getPaymentStatusCached({
    required String orderId,
  }) async {
    final now = DateTime.now();
    final cacheTime = _cacheTimestamps[orderId];

    // Return cached data if still fresh
    if (cacheTime != null &&
        now.difference(cacheTime).inSeconds < _cacheDurationSeconds &&
        _statusCache[orderId] != null) {
      return _statusCache[orderId]!;
    }

    // Fetch fresh data
    final status = await checkPaymentStatus(orderId: orderId);
    _statusCache[orderId] = status;
    _cacheTimestamps[orderId] = now;
    return status;
  }

  /// Clear cache
  void clearCache([String? orderId]) {
    if (orderId != null) {
      _statusCache.remove(orderId);
      _cacheTimestamps.remove(orderId);
    } else {
      _statusCache.clear();
      _cacheTimestamps.clear();
    }
  }

  /// Format payment status for display
  String formatPaymentStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Chờ xử lý';
      case 'pending_verification':
        return 'Chờ xác nhận';
      case 'verified':
      case 'confirmed':
        return 'Đã xác nhận';
      case 'failed':
      case 'rejected':
        return 'Thất bại';
      default:
        return status;
    }
  }

  /// Get status color for UI display
  String getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'pending_verification':
        return 'orange';
      case 'verified':
      case 'confirmed':
        return 'green';
      case 'failed':
      case 'rejected':
        return 'red';
      default:
        return 'grey';
    }
  }

  /// Get status icon for UI display
  String getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'pending_verification':
        return 'hourglass_empty';
      case 'verified':
      case 'confirmed':
        return 'check_circle';
      case 'failed':
      case 'rejected':
        return 'cancel';
      default:
        return 'help';
    }
  }
}
