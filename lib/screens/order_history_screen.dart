import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/order_service.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

// ENUM: Kết hợp Sắp xếp và Lọc trạng thái vào một menu duy nhất
enum OrderFilterOption {
  dateNewest,
  priceAsc,
  priceDesc,
  onlyPending,
  onlyCompleted,
  onlyCancelled,
  all
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final OrderService _orderService = OrderService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _orders = [];

  // --- BIẾN CHO TÌM KIẾM & BỘ LỌC TỔNG HỢP ---
  String _searchQuery = "";
  OrderFilterOption _currentOption = OrderFilterOption.dateNewest;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- 1. LOGIC PHÂN QUYỀN LẤY DỮ LIỆU ---
  Future<void> _fetchOrders() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final String userId = authProvider.userId;
    final String role = authProvider.user?.role ?? "Customer";

    // Admin/User: Lấy tất cả | Customer: Chỉ lấy đơn của chính mình
    final String? userIdParam = (role == "Admin" || role == "User") ? null : userId;

    final data = await _orderService.getOrders(userId: userIdParam);

    if (mounted) {
      setState(() {
        _orders = data;
        _isLoading = false;
      });
    }
  }

  // --- LOGIC LỌC VÀ SẮP XẾP TỔNG HỢP ---
  List<Map<String, dynamic>> _getProcessedOrders() {
    // A. Lọc theo trạng thái đơn hàng
    List<Map<String, dynamic>> result = _orders;

    if (_currentOption == OrderFilterOption.onlyPending) {
      result = result.where((o) => (o['status'] ?? o['Status'] ?? '').toString().toLowerCase() == 'pending').toList();
    } else if (_currentOption == OrderFilterOption.onlyCompleted) {
      result = result.where((o) => (o['status'] ?? o['Status'] ?? '').toString().toLowerCase() == 'completed').toList();
    } else if (_currentOption == OrderFilterOption.onlyCancelled) {
      result = result.where((o) => (o['status'] ?? o['Status'] ?? '').toString().toLowerCase() == 'cancelled').toList();
    }

    // B. Lọc theo tìm kiếm (Search)
    result = result.where((order) {
      final query = _searchQuery.toLowerCase();
      final String id = (order['id'] ?? order['Id'] ?? '').toString().toLowerCase();
      final String customerName = (order['fullName'] ?? order['FullName'] ?? '').toString().toLowerCase();

      final items = (order['items'] ?? order['Items'] ?? []) as List<dynamic>;
      bool hasProduct = items.any((item) {
        final product = item['product'] ?? item['Product'];
        final String prodName = (product != null ? product['name'] ?? '' : '').toString().toLowerCase();
        return prodName.contains(query);
      });

      return id.contains(query) || customerName.contains(query) || hasProduct;
    }).toList();

    // C. Sắp xếp dữ liệu (Sort)
    result.sort((a, b) {
      if (_currentOption == OrderFilterOption.priceAsc || _currentOption == OrderFilterOption.priceDesc) {
        final double priceA = double.tryParse((a['totalAmount'] ?? a['TotalAmount'] ?? 0).toString()) ?? 0.0;
        final double priceB = double.tryParse((b['totalAmount'] ?? b['TotalAmount'] ?? 0).toString()) ?? 0.0;
        return _currentOption == OrderFilterOption.priceAsc ? priceA.compareTo(priceB) : priceB.compareTo(priceA);
      } else {
        final dateA = DateTime.tryParse(a['orderDate']?.toString() ?? a['OrderDate']?.toString() ?? '') ?? DateTime(2000);
        final dateB = DateTime.tryParse(b['orderDate']?.toString() ?? b['OrderDate']?.toString() ?? '') ?? DateTime(2000);
        return dateB.compareTo(dateA);
      }
    });

    return result;
  }

  // --- HÀM GOM NHÓM THEO TÊN KHÁCH ---
  Map<String, List<Map<String, dynamic>>> _groupOrdersByCustomer(List<Map<String, dynamic>> orders) {
    Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var order in orders) {
      final String customerName = (order['fullName'] ?? order['FullName'] ?? "Khách lẻ").toString();
      if (!grouped.containsKey(customerName)) {
        grouped[customerName] = [];
      }
      grouped[customerName]!.add(order);
    }
    return grouped;
  }

  // XÁC NHẬN ĐƠN HÀNG (Dành cho Nhân viên)
  Future<void> _confirmOrder(dynamic orderId) async {
    showDialog(context: context, barrierDismissible: false, builder: (ctx) => const Center(child: CircularProgressIndicator()));
    bool success = await _orderService.updateOrderStatus(orderId, "Completed");
    if (!mounted) return;
    Navigator.pop(context);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã xác nhận đơn hàng!"), backgroundColor: Colors.green));
      _fetchOrders();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi cập nhật đơn hàng"), backgroundColor: Colors.red));
    }
  }

  // HỦY ĐƠN HÀNG (Dành cho Khách hàng - Sẽ hoàn kho tại Backend)
  Future<void> _cancelOrder(dynamic orderId) async {
    bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xác nhận hủy"),
        content: const Text("Bạn có chắc chắn muốn hủy đơn hàng này không? Số lượng sản phẩm sẽ được hoàn lại kho."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Quay lại")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Hủy đơn", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm != true) return;

    showDialog(context: context, barrierDismissible: false, builder: (ctx) => const Center(child: CircularProgressIndicator()));
    bool success = await _orderService.updateOrderStatus(orderId, "Cancelled");
    if (!mounted) return;
    Navigator.pop(context);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã hủy đơn hàng và hoàn kho thành công!"), backgroundColor: Colors.orange));
      _fetchOrders();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi khi hủy đơn hàng"), backgroundColor: Colors.red));
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending': return Colors.orange;
      case 'completed': return Colors.green;
      case 'cancelled': return Colors.red;
      default: return Colors.blue;
    }
  }

  String _formatDate(String? isoString) {
    if (isoString == null || isoString.isEmpty) return "N/A";
    try {
      final date = DateTime.parse(isoString);
      return DateFormat('dd/MM/yyyy HH:mm').format(date);
    } catch (_) {
      return isoString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final role = auth.user?.role ?? "Customer";

    final bool isStaff = (role == "Admin" || role == "User");
    final String title = isStaff ? "Quản lý đơn hàng" : "Lịch sử đơn hàng";

    final flatOrders = _getProcessedOrders();
    final groupedOrders = _groupOrdersByCustomer(flatOrders);
    final sortedCustomerNames = groupedOrders.keys.toList()..sort();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F12) : const Color(0xFFF2F2F7),
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        actions: [
          PopupMenuButton<OrderFilterOption>(
            icon: const Icon(Icons.sort),
            tooltip: "Sắp xếp & Lọc",
            onSelected: (result) => setState(() => _currentOption = result),
            itemBuilder: (BuildContext context) => <PopupMenuEntry<OrderFilterOption>>[
              const PopupMenuItem(value: OrderFilterOption.dateNewest, child: Row(children: [Icon(Icons.access_time, size: 18), SizedBox(width: 8), Text('Mới nhất')])),
              const PopupMenuItem(value: OrderFilterOption.priceAsc, child: Row(children: [Icon(Icons.arrow_upward, size: 18), SizedBox(width: 8), Text('Giá: Thấp -> Cao')])),
              const PopupMenuItem(value: OrderFilterOption.priceDesc, child: Row(children: [Icon(Icons.arrow_downward, size: 18), SizedBox(width: 8), Text('Giá: Cao -> Thấp')])),
              const PopupMenuDivider(),
              const PopupMenuItem(value: OrderFilterOption.onlyPending, child: Row(children: [Icon(Icons.pending_actions, size: 18), SizedBox(width: 8), Text('Chờ xác nhận')])),
              const PopupMenuItem(value: OrderFilterOption.onlyCompleted, child: Row(children: [Icon(Icons.check_circle_outline, size: 18), SizedBox(width: 8), Text('Đã xác nhận')])),
              const PopupMenuItem(value: OrderFilterOption.onlyCancelled, child: Row(children: [Icon(Icons.cancel_outlined, size: 18), SizedBox(width: 8), Text('Đã hủy')])),
              const PopupMenuItem(value: OrderFilterOption.all, child: Row(children: [Icon(Icons.list_alt, size: 18), SizedBox(width: 8), Text('Tất cả đơn hàng')])),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchOrders,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: isStaff ? "Tìm khách, sản phẩm, mã đơn..." : "Tìm sản phẩm, mã đơn...",
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty ? IconButton(icon: const Icon(Icons.clear), onPressed: () { _searchController.clear(); setState(() => _searchQuery = ""); FocusScope.of(context).unfocus(); }) : null,
                  filled: true,
                  fillColor: isDark ? Colors.grey.withOpacity(0.1) : Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),
            Expanded(
              child: _isLoading ? const Center(child: CircularProgressIndicator()) : flatOrders.isEmpty ? _buildEmptyState(isDark) : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                itemCount: sortedCustomerNames.length,
                itemBuilder: (context, index) {
                  final customerName = sortedCustomerNames[index];
                  final customerOrders = groupedOrders[customerName]!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isStaff) Padding(padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 4), child: Row(children: [Icon(Icons.person, size: 18, color: colorScheme.primary), const SizedBox(width: 8), Text("$customerName (${customerOrders.length} đơn)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: colorScheme.primary))])) else const SizedBox(height: 12),
                      ...customerOrders.map((order) => Padding(padding: const EdgeInsets.only(bottom: 16.0), child: _buildOrderItem(order, isStaff, isDark, formatCurrency, colorScheme))),
                      if (isStaff && index < sortedCustomerNames.length - 1) Divider(color: Colors.grey.withOpacity(0.2), thickness: 1, height: 30),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderItem(Map<String, dynamic> order, bool isStaff, bool isDark, NumberFormat formatCurrency, ColorScheme colorScheme) {
    final status = (order['status'] ?? order['Status'] ?? 'Unknown').toString();
    final total = double.tryParse((order['totalAmount'] ?? order['TotalAmount'] ?? 0).toString()) ?? 0.0;
    final id = order['id'] ?? order['Id'];
    final displayId = id?.toString() ?? '---';
    final date = (order['orderDate'] ?? order['OrderDate'])?.toString();
    final address = (order['address'] ?? order['Address'] ?? 'Chưa cập nhật').toString();
    final items = (order['items'] ?? order['Items'] ?? []) as List<dynamic>;

    final statusColor = _getStatusColor(status);
    final bool isPending = status.toLowerCase() == 'pending';
    final bool isCompleted = status.toLowerCase() == 'completed';
    final bool isCancelled = status.toLowerCase() == 'cancelled';

    return Container(
      decoration: BoxDecoration(
        color: isCompleted ? (isDark ? Colors.green.withOpacity(0.15) : Colors.green.withOpacity(0.08)) : (isCancelled ? (isDark ? Colors.red.withOpacity(0.1) : Colors.red.withOpacity(0.05)) : (isDark ? const Color(0xFF1E1E24) : Colors.white)),
        borderRadius: BorderRadius.circular(20),
        border: isCompleted ? Border.all(color: Colors.green.withOpacity(0.3), width: 1) : (isCancelled ? Border.all(color: Colors.red.withOpacity(0.2)) : null),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: ExpansionTile(
        shape: const Border(),
        leading: isCompleted ? const Icon(Icons.check_circle, color: Colors.green) : (isCancelled ? const Icon(Icons.cancel, color: Colors.red) : Icon(Icons.inventory_2_outlined, color: statusColor)),
        title: Text("Đơn hàng #$displayId", style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_formatDate(date), style: const TextStyle(fontSize: 12, color: Colors.grey)),
            if (isCompleted) const Padding(padding: EdgeInsets.only(top: 4.0), child: Text("ĐÃ XÁC NHẬN", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green))) else if (isCancelled) const Padding(padding: EdgeInsets.only(top: 4.0), child: Text("ĐÃ HỦY", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.red))) else Padding(padding: const EdgeInsets.only(top: 4.0), child: Text(status.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: statusColor))),
          ],
        ),
        trailing: Text(formatCurrency.format(total), style: TextStyle(fontWeight: FontWeight.bold, color: isCompleted ? Colors.green : (isCancelled ? Colors.red : colorScheme.primary))),
        children: [
          const Divider(indent: 20, endIndent: 20),
          ...items.map((item) {
            final qty = item['quantity'] ?? item['Quantity'] ?? 0;
            final price = double.tryParse((item['price'] ?? item['Price'] ?? 0).toString()) ?? 0.0;
            final productObj = item['product'] ?? item['Product'];
            final String productName = (productObj != null) ? (productObj['name'] ?? "Sản phẩm") : "Sản phẩm (Đã xóa)";
            return ListTile(dense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 20), title: Text(productName, style: const TextStyle(fontWeight: FontWeight.w500)), trailing: Text("${qty}x ${formatCurrency.format(price)}"));
          }).toList(),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Row(children: [const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey), const SizedBox(width: 8), Expanded(child: Text("Giao đến: $address", style: const TextStyle(fontSize: 12, color: Colors.grey)))])),

          // NÚT HÀNH ĐỘNG
          if (isStaff && isPending)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => _confirmOrder(id), style: FilledButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), icon: const Icon(Icons.check_circle_outline), label: const Text("Xác nhận đơn hàng & Giao ngay"))))
          else if (!isStaff && isPending)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () => _cancelOrder(id), style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), icon: const Icon(Icons.delete_forever_outlined), label: const Text("Hủy đơn hàng")))),

          if (isCompleted) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Container(padding: const EdgeInsets.symmetric(vertical: 12), width: double.infinity, decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.withOpacity(0.3))), child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.verified, color: Colors.green, size: 20), SizedBox(width: 8), Text("Đơn hàng đã được xử lý thành công", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))])),),
          if (isCancelled) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Container(padding: const EdgeInsets.symmetric(vertical: 12), width: double.infinity, decoration: BoxDecoration(color: Colors.red.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.withOpacity(0.2))), child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.cancel_presentation_rounded, color: Colors.red, size: 20), SizedBox(width: 8), Text("Đơn hàng đã bị hủy", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))])),),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    if (_searchQuery.isNotEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.search_off, size: 80, color: Colors.grey.withOpacity(0.5)), const SizedBox(height: 16), Text("Không tìm thấy kết quả cho \"$_searchQuery\"")]));
    return SingleChildScrollView(physics: const AlwaysScrollableScrollPhysics(), child: Container(height: MediaQuery.of(context).size.height * 0.7, alignment: Alignment.center, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey.withOpacity(0.5)), const SizedBox(height: 16), const Text("Không tìm thấy đơn hàng nào"), const SizedBox(height: 10), const Text("(Kéo xuống để tải lại)", style: TextStyle(fontSize: 12, color: Colors.grey))])));
  }
}