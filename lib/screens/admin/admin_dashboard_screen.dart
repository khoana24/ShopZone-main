import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:ck/models/payment.dart';
import 'package:ck/services/firestore_service.dart';
import 'package:ck/utils/theme.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  double _totalRevenue = 0;
  bool _isLoadingRevenue = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final revenue = await _firestoreService.getTotalRevenue();
      setState(() {
        _totalRevenue = revenue;
        _isLoadingRevenue = false;
      });
    } catch (e) {
      setState(() => _isLoadingRevenue = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Control Panel'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStats,
          )
        ],
      ),
      body: Column(
        children: [
          // Thẻ thống kê doanh thu
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.attach_money, color: Colors.white, size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tổng doanh thu đã duyệt',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        _isLoadingRevenue
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white))
                            : Text(
                                '\$${_totalRevenue.toStringAsFixed(2)}',
                                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Header phần danh sách cần duyệt
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Giao dịch chờ xác minh minh chứng',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Danh sách Stream Payments pending
          Expanded(
            child: StreamBuilder<List<Payment>>(
              stream: _firestoreService.getPendingPayments(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('Không có đơn thanh toán nào đang chờ duyệt.', style: TextStyle(color: AppColors.textHint)),
                  );
                }

                final payments = snapshot.data!;

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: payments.length,
                  itemBuilder: (context, index) {
                    final payment = payments[index];
                    return Card(
                      color: AppColors.surfaceLight,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Đơn #${payment.orderId.substring(0, 8).toUpperCase()}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                ),
                                Text(
                                  '\$${payment.amount.toStringAsFixed(2)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 16),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            
                            // Nút xem trước ảnh minh chứng tải lên
                            if (payment.receiptUrl?.isNotEmpty == true)
                              GestureDetector(
                                onTap: () => _showReceiptImage(context, payment.receiptUrl!),
                                child: Container(
                                  height: 120,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceLighter,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: CachedNetworkImage(
                                      imageUrl: payment.receiptUrl!,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => const Center(child: Icon(Icons.image, color: AppColors.textHint)),
                                      errorWidget: (context, url, error) => const Center(child: Icon(Icons.broken_image, color: AppColors.error)),
                                    ),
                                  ),
                                ),
                              )
                            else
                              const Text('Khách hàng chưa tải lên biên lai', style: TextStyle(color: AppColors.warning, fontStyle: FontStyle.italic)),

                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                                  icon: const Icon(Icons.close, size: 18),
                                  label: const Text('Từ chối'),
                                  onPressed: () => _firestoreService.rejectPayment(payment.id, payment.orderId, 'Biên lai không hợp lệ'),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                                  icon: const Icon(Icons.check, size: 18, color: Colors.white),
                                  label: const Text('Duyệt đơn', style: TextStyle(color: Colors.white)),
                                  onPressed: () async {
                                    await _firestoreService.verifyPaymentAndOrder(payment.id, payment.orderId);
                                    _loadStats(); // Cập nhật lại tổng doanh thu
                                  },
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Dialog phóng to ảnh minh chứng để Admin đối chiếu số tài khoản/số tiền
  void _showReceiptImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: InteractiveViewer(
          child: CachedNetworkImage(imageUrl: imageUrl),
        ),
      ),
    );
  }
}