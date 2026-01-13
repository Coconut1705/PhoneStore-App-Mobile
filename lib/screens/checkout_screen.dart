import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'order_success_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../services/order_service.dart';
import '../widgets/m3_glass_card.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  String _paymentMethod = "COD";
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user != null) {
      _nameController.text = user.fullName;
    }
  }

  Future<void> _submitOrder(CartProvider cart, AuthProvider auth) async {
    if (!_formKey.currentState!.validate()) return;

    final String currentUserId = auth.userId;

    // CHẶN: Nếu ID vẫn trống thì không cho đặt hàng để tránh lỗi DB
    if (currentUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lỗi: Không tìm thấy ID người dùng. Vui lòng đăng nhập lại!")),
      );
      return;
    }

    setState(() => _isProcessing = true);

    print(">>> [CHECKOUT] Đang gửi đơn hàng. UserId: $currentUserId");

    final Map<String, dynamic>? createdOrder = await OrderService().placeOrder(
      fullName: _nameController.text,
      phone: _phoneController.text,
      address: _addressController.text,
      paymentMethod: _paymentMethod,
      totalAmount: cart.totalAmount,
      items: cart.items,
      userId: currentUserId,
    );

    setState(() => _isProcessing = false);

    if (createdOrder != null) {
      cart.clearCart();
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => OrderSuccessScreen(orderData: createdOrder)),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lỗi server khi đặt hàng. Kiểm tra Console!"), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text("Xác nhận đơn hàng")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Địa chỉ giao hàng", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              M3GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildTextField(_nameController, "Họ và tên", Icons.person),
                      const SizedBox(height: 12),
                      _buildTextField(_phoneController, "Số điện thoại", Icons.phone, isNumber: true),
                      const SizedBox(height: 12),
                      _buildTextField(_addressController, "Địa chỉ cụ thể", Icons.location_on, maxLines: 2),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text("Thanh toán", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              M3GlassCard(
                child: Column(
                  children: [
                    RadioListTile<String>(
                      title: const Text("Tiền mặt (COD)"),
                      value: "COD",
                      groupValue: _paymentMethod,
                      onChanged: (val) => setState(() => _paymentMethod = val!),
                    ),
                    RadioListTile<String>(
                      title: const Text("Chuyển khoản"),
                      value: "Banking",
                      groupValue: _paymentMethod,
                      onChanged: (val) => setState(() => _paymentMethod = val!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              M3GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Tổng thanh toán:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(formatCurrency.format(cart.totalAmount),
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: colorScheme.primary)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _isProcessing ? null : () => _submitOrder(cart, auth),
                  child: _isProcessing
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("HOÀN TẤT ĐẶT HÀNG"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, IconData icon, {bool isNumber = false, int maxLines = 1}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
      maxLines: maxLines,
      validator: (val) => (val == null || val.isEmpty) ? "Vui lòng nhập $label" : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
      ),
    );
  }
}