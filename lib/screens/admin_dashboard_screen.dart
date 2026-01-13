import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

// Import Providers
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';

// Import Services
import '../services/api_service.dart';
import '../services/order_service.dart';

// Import Widgets
import '../widgets/m3_glass_card.dart';

// Import Screens
import 'admin_product_list_screen.dart';
import 'order_history_screen.dart';
import 'revenue_report_screen.dart';
import 'admin_user_list_screen.dart';
import 'login_screen.dart'; // Đã thêm import màn hình Login

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _pendingOrdersCount = 0;
  int _userCount = 0;
  double _monthRevenue = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    try {
      final orderService = OrderService();
      final apiService = ApiService();

      final orders = await orderService.getOrders(userId: null);
      final pending = orders.where((o) => (o['status'] ?? '').toString().toLowerCase() == 'pending').length;

      final completedOrders = orders.where((o) => (o['status'] ?? '').toString().toLowerCase() == 'completed');
      double revenue = 0;
      for (var o in completedOrders) {
        revenue += double.tryParse((o['totalAmount'] ?? 0).toString()) ?? 0;
      }

      final users = await apiService.getAllUsers();
      final userCount = users.length;

      if (mounted) {
        setState(() {
          _pendingOrdersCount = pending;
          _monthRevenue = revenue;
          _userCount = userCount;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- HÀM XỬ LÝ ĐĂNG XUẤT HOÀN CHỈNH ---
  void _handleLogout(BuildContext context, AuthProvider auth) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Colors.red),
            SizedBox(width: 10),
            Text("Đăng xuất"),
          ],
        ),
        content: const Text("Bạn có chắc chắn muốn thoát khỏi hệ thống quản trị không?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Hủy bỏ"),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              // 1. Đóng dialog
              Navigator.pop(ctx);

              // 2. Xóa dữ liệu user trong Provider
              auth.logout();

              // 3. Quay về màn hình Login và xóa sạch lịch sử stack các màn hình trước đó
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false, // Không cho phép nhấn Back quay lại Dashboard
              );
            },
            child: const Text("Đăng xuất"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final colorScheme = Theme.of(context).colorScheme;
    final formatCurrency = NumberFormat.simpleCurrency(locale: 'vi_VN', decimalDigits: 0);

    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -50, left: -50,
            child: CircleAvatar(
              radius: 120,
              backgroundColor: colorScheme.primary.withOpacity(0.1),
            ),
          ),

          CustomScrollView(
            slivers: [
              SliverAppBar.large(
                backgroundColor: Colors.transparent,
                title: const Text("Quản trị hệ thống", style: TextStyle(fontWeight: FontWeight.bold)),
                actions: [
                  IconButton.filledTonal(
                    onPressed: () => themeProvider.toggleTheme(),
                    icon: Icon(themeProvider.isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: IconButton.filledTonal(
                      // SỬA TẠI ĐÂY: Gọi hàm xử lý đăng xuất
                      onPressed: () => _handleLogout(context, auth),
                      icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                    ),
                  ),
                ],
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Xin chào, ${auth.user?.fullName ?? 'Admin'}",
                        style: TextStyle(fontSize: 16, color: colorScheme.onSurface.withOpacity(0.6)),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: _isLoading
                    ? const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()))
                    : SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.1,
                  ),
                  delegate: SliverChildListDelegate([
                    _buildMenuItem(
                      context,
                      icon: Icons.inventory_2_outlined,
                      label: "Sản phẩm",
                      info: "Quản lý kho máy",
                      color: Colors.blue,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminProductListScreen())),
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.shopping_cart_outlined,
                      label: "Đơn hàng",
                      info: "$_pendingOrdersCount đơn chờ xử lý",
                      color: Colors.orange,
                      onTap: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen()));
                        _fetchDashboardData();
                      },
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.people_outline_rounded,
                      label: "Người dùng",
                      info: "$_userCount thành viên",
                      color: Colors.green,
                      onTap: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminUserListScreen()));
                        _fetchDashboardData();
                      },
                    ),
                    _buildMenuItem(
                      context,
                      icon: Icons.analytics_outlined,
                      label: "Thống kê",
                      info: formatCurrency.format(_monthRevenue),
                      color: Colors.purple,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RevenueReportScreen())),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(
      BuildContext context, {
        required IconData icon,
        required String label,
        required String info,
        required Color color,
        required VoidCallback onTap,
      }) {
    return M3GlassCard(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(info, style: const TextStyle(fontSize: 12, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}