import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/m3_glass_card.dart';

class OrderSuccessScreen extends StatelessWidget {
  final Map<String, dynamic> orderData;

  const OrderSuccessScreen({super.key, required this.orderData});

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final colorScheme = Theme.of(context).colorScheme;

    // [FIX AN TOÀN]: Sử dụng ?.toString() ?? "..." để không bao giờ bị lỗi null
    final fullName = orderData['fullName']?.toString() ?? "Khách hàng";
    final phone = orderData['phoneNumber']?.toString() ?? "Chưa cung cấp";
    final address = orderData['address']?.toString() ?? "Chưa cung cấp";
    final payMethod = orderData['paymentMethod'] == "COD" ? "Tiền mặt (COD)" : "Chuyển khoản";
    final total = double.tryParse(orderData['totalAmount'].toString()) ?? 0.0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              // ICON THÀNH CÔNG
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 80),
              ),
              const SizedBox(height: 24),
              const Text(
                "ĐẶT HÀNG THÀNH CÔNG!",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green),
              ),
              const SizedBox(height: 8),
              const Text(
                "Cảm ơn bạn đã mua sắm tại cửa hàng.\nĐơn hàng của bạn đang được xử lý.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 40),

              // CHI TIẾT ĐƠN HÀNG
              Align(
                alignment: Alignment.centerLeft,
                child: Text("CHI TIẾT ĐƠN HÀNG", style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary, letterSpacing: 1.2)),
              ),
              const SizedBox(height: 12),

              M3GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildRow("Người nhận:", fullName),
                      const Divider(height: 24),
                      _buildRow("Số điện thoại:", phone),
                      const Divider(height: 24),
                      _buildRow("Địa chỉ:", address),
                      const Divider(height: 24),
                      _buildRow("Thanh toán:", payMethod),
                      const Divider(height: 24),
                      _buildRow("Tổng tiền:", formatCurrency.format(total), isBold: true, color: Colors.red),
                      const Divider(height: 24),
                      // TRẠNG THÁI
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Trạng thái:", style: TextStyle(color: Colors.grey)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.orange),
                            ),
                            child: const Text("⏳ Chờ xác nhận", style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12)),
                          )
                        ],
                      )
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // NÚT VỀ TRANG CHỦ
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  onPressed: () {
                    // Xóa hết các màn hình cũ và về trang chủ
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  icon: const Icon(Icons.home_rounded),
                  label: const Text("VỀ TRANG CHỦ", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isBold = false, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 100, child: Text(label, style: const TextStyle(color: Colors.grey))),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: 15, color: color),
          ),
        ),
      ],
    );
  }
}