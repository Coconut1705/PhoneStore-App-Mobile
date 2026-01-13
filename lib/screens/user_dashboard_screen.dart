import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart'; // Import để dùng DarkMode
import '../services/order_service.dart';
import '../widgets/m3_glass_card.dart';
import 'admin_product_list_screen.dart';
import 'order_history_screen.dart';
import 'login_screen.dart'; // Import màn hình đăng nhập

class UserDashboardScreen extends StatefulWidget {
  const UserDashboardScreen({super.key});

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  final OrderService _orderService = OrderService();
  int _pendingOrdersCount = 0;
  bool _isLoadingCount = true;

  @override
  void initState() {
    super.initState();
    _fetchPendingOrdersCount();
  }

  Future<void> _fetchPendingOrdersCount() async {
    if (!mounted) return;
    setState(() => _isLoadingCount = true);
    try {
      // Lấy toàn bộ đơn hàng từ DB để đếm thực tế
      final allOrders = await _orderService.getOrders();

      final pendingOrders = allOrders.where((order) {
        final status = (order['status'] ?? order['Status'] ?? "").toString().toLowerCase();
        return status == "pending";
      }).toList();

      if (mounted) {
        setState(() {
          _pendingOrdersCount = pendingOrders.length;
          _isLoadingCount = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingCount = false);
    }
  }

  // --- HÀM XỬ LÝ ĐĂNG XUẤT ---
  void _handleLogout() {
    context.read<AuthProvider>().logout();
    // Xóa sạch lịch sử các trang trước đó và quay về Login
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
    );
  }

  // --- PANEL CÀI ĐẶT DARKMODE ---
  void _showSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        final themeProvider = Provider.of<ThemeProvider>(ctx);
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Cài đặt giao diện", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              SwitchListTile(
                title: const Text("Chế độ tối (Dark Mode)"),
                secondary: Icon(themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode),
                value: themeProvider.isDarkMode,
                onChanged: (val) => themeProvider.toggleTheme(),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F12) : const Color(0xFFF2F2F7),
      appBar: AppBar(
        title: const Text("NHÂN VIÊN VẬN HÀNH", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => _showSettings(context),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _fetchPendingOrdersCount),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            onPressed: _handleLogout, // Gọi hàm đăng xuất
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchPendingOrdersCount,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeHeader(auth, colorScheme),
              const SizedBox(height: 24),
              const Text("Tác vụ quản lý", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),

              // TÁC VỤ 1: KHO
              M3GlassCard(
                child: ListTile(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminProductListScreen())),
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.withOpacity(0.1),
                    child: const Icon(Icons.inventory_2_rounded, color: Colors.blue),
                  ),
                  title: const Text("Cập nhật tồn kho", style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text("Chỉ sửa số lượng sản phẩm"),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
              const SizedBox(height: 16),

              // TÁC VỤ 2: ĐƠN HÀNG
              M3GlassCard(
                child: ListTile(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen())).then((_) => _fetchPendingOrdersCount()),
                  leading: CircleAvatar(
                    backgroundColor: Colors.orange.withOpacity(0.1),
                    child: const Icon(Icons.local_shipping_rounded, color: Colors.orange),
                  ),
                  title: const Text("Xác nhận đơn hàng", style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(_isLoadingCount ? "Đang tải dữ liệu..." : "Có $_pendingOrdersCount đơn hàng đang chờ duyệt"),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: _pendingOrdersCount > 0 ? Colors.red : Colors.grey,
                        borderRadius: BorderRadius.circular(12)),
                    child: Text("$_pendingOrdersCount", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeHeader(AuthProvider auth, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [colorScheme.primary, colorScheme.secondary]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          const CircleAvatar(radius: 30, child: Icon(Icons.person_pin_rounded, size: 30)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Nhân viên vận hành", style: TextStyle(color: Colors.white70, fontSize: 14)),
                Text(auth.user?.fullName ?? "Staff Member", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}