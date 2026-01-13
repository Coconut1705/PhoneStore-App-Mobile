import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/product_model.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../services/api_service.dart';
import '../widgets/m3_glass_card.dart';
import 'admin_product_form_screen.dart';
import 'cart_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductModel product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final ApiService _apiService = ApiService();
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    // 1. Lấy thông tin Role và Token từ Provider
    final auth = Provider.of<AuthProvider>(context);
    final String role = auth.user?.role ?? "Customer";
    final String? token = auth.user?.token;

    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    // 2. Kiểm tra trạng thái tồn kho
    bool isOutOfStock = widget.product.stock <= 0;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: IconButton.filledTonal(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
        ),
        actions: [
          // Hiển thị icon giỏ hàng cho Customer
          if (role == "Customer")
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: IconButton.filledTonal(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
                icon: const Icon(Icons.shopping_cart_outlined),
              ),
            )
        ],
      ),
      body: Stack(
        children: [
          // NỀN VÀ HÌNH ẢNH SẢN PHẨM
          _buildProductImage(isDark, colorScheme),

          // LỚP KÍNH MỜ CHỨA THÔNG TIN VÀ NÚT CHỨC NĂNG
          Positioned(
            bottom: 0, left: 0, right: 0,
            height: MediaQuery.of(context).size.height * 0.52,
            child: M3GlassCard(
              borderRadius: 40,
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(isOutOfStock, colorScheme),
                    const SizedBox(height: 16),
                    Text(
                      widget.product.name,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatCurrency.format(widget.product.price),
                      style: TextStyle(fontSize: 22, color: colorScheme.primary, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 24),
                    const Text("Mô tả sản phẩm", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Text(
                          widget.product.description,
                          style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, height: 1.6, fontSize: 15),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // HỆ THỐNG NÚT BẤM PHÂN QUYỀN (Role-based Actions)
                    _buildActionButtons(context, role, token, isOutOfStock, colorScheme),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget hiển thị ảnh sản phẩm với hiệu ứng Hero
  Widget _buildProductImage(bool isDark, ColorScheme colorScheme) {
    return Positioned(
      top: 0, left: 0, right: 0,
      height: MediaQuery.of(context).size.height * 0.6,
      child: Container(
        color: isDark ? const Color(0xFF1A1A1E) : const Color(0xFFE1E1E6),
        padding: const EdgeInsets.fromLTRB(40, 80, 40, 40),
        child: Hero(
          tag: 'p-${widget.product.id}',
          child: Image.network(
            widget.product.imageUrl,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.broken_image_outlined, size: 100, color: Colors.grey),
          ),
        ),
      ),
    );
  }

  // Header chứa Tag loại sản phẩm và số lượng kho
  Widget _buildHeader(bool isOutOfStock, ColorScheme colorScheme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isOutOfStock ? Colors.redAccent.withOpacity(0.1) : colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            isOutOfStock ? "HẾT HÀNG" : widget.product.category.toUpperCase(),
            style: TextStyle(color: isOutOfStock ? Colors.redAccent : colorScheme.primary, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
        Text("Trong kho: ${widget.product.stock}", style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  // HÀM ĐIỀU PHỐI NÚT BẤM DỰA TRÊN VAI TRÒ (ROLE)
  Widget _buildActionButtons(BuildContext context, String role, String? token, bool isOutOfStock, ColorScheme colorScheme) {
    if (_isDeleting) return const Center(child: CircularProgressIndicator());

    // 1. Role: ADMIN (Quyền Sửa và Xóa)
    if (role == "Admin") {
      return Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () async {
                // Mở màn hình sửa
                final bool? result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AdminProductFormScreen(product: widget.product)),
                );
                // Nếu đã sửa xong (result == true), đóng màn hình chi tiết để List bên ngoài refresh
                if (result == true && context.mounted) {
                  Navigator.pop(context, true);
                }
              },
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text("Sửa máy"),
            ),
          ),
          const SizedBox(width: 12),
          IconButton.filled(
            onPressed: () => _confirmDelete(context, token),
            icon: const Icon(Icons.delete_sweep_rounded),
            style: IconButton.styleFrom(backgroundColor: Colors.redAccent),
          ),
        ],
      );
    }

    // 2. Role: USER (Nhân viên - Quyền cập nhật kho)
    if (role == "User") {
      return SizedBox(
        width: double.infinity,
        height: 56,
        child: FilledButton.icon(
          onPressed: () async {
            // User mở form sửa -> Form sẽ tự động khóa các ô khác, chỉ cho sửa Stock
            final bool? result = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AdminProductFormScreen(product: widget.product)),
            );
            if (result == true && context.mounted) {
              Navigator.pop(context, true);
            }
          },
          icon: const Icon(Icons.inventory_rounded),
          label: const Text("Cập nhật kho hàng"),
          style: FilledButton.styleFrom(backgroundColor: Colors.orangeAccent),
        ),
      );
    }

    // 3. Role: CUSTOMER (Khách hàng - Quyền mua hàng)
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: isOutOfStock
            ? null // Vô hiệu hóa nếu hết hàng
            : () {
          // --- LOGIC THÊM VÀO GIỎ HÀNG ---
          Provider.of<CartProvider>(context, listen: false).addItem(widget.product);

          // Hiển thị thông báo và nút Xem giỏ
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Đã thêm ${widget.product.name} vào giỏ"),
              duration: const Duration(seconds: 2),
              action: SnackBarAction(
                label: "XEM GIỎ",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CartScreen()),
                  );
                },
              ),
            ),
          );
        },
        icon: Icon(isOutOfStock ? Icons.not_interested_rounded : Icons.add_shopping_cart_rounded),
        label: Text(isOutOfStock ? "Tạm hết hàng" : "Thêm vào giỏ hàng"),
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: isOutOfStock ? Colors.grey.withOpacity(0.3) : null,
        ),
      ),
    );
  }

  // Logic Xóa sản phẩm dành cho Admin
  Future<void> _confirmDelete(BuildContext context, String? token) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xác nhận xóa?"),
        content: Text("Bạn có chắc chắn muốn xóa ${widget.product.name} khỏi hệ thống?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Hủy")),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true), child: const Text("Xóa ngay", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isDeleting = true);
      bool success = await _apiService.deleteProduct(widget.product.id, token);
      setState(() => _isDeleting = false);

      if (success) {
        if (mounted) {
          // Trở về màn hình danh sách và báo hiệu cần reload
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã xóa sản phẩm thành công")));
        }
      }
    }
  }
}