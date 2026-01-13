import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/theme_provider.dart';
import '../services/api_service.dart';
import '../models/product_model.dart';
import '../widgets/m3_glass_card.dart';
import 'product_detail_screen.dart';
import 'cart_screen.dart';
import 'order_history_screen.dart';
import 'login_screen.dart';

enum SortType { priceAsc, priceDesc, nameAZ, nameZA }

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final ApiService _apiService = ApiService();

  List<ProductModel> _allProducts = [];
  List<ProductModel> _filteredProducts = [];
  bool _isLoading = true;
  String _searchQuery = "";
  SortType _currentSort = SortType.nameAZ;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final products = await _apiService.getProducts();
      if (mounted) {
        setState(() {
          _allProducts = products;
          _filteredProducts = products;
          _applyFilterAndSort();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      print("Lỗi tải sản phẩm: $e");
    }
  }

  void _applyFilterAndSort() {
    setState(() {
      _filteredProducts = _allProducts.where((p) {
        return p.name.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();

      switch (_currentSort) {
        case SortType.priceAsc:
          _filteredProducts.sort((a, b) => a.price.compareTo(b.price));
          break;
        case SortType.priceDesc:
          _filteredProducts.sort((a, b) => b.price.compareTo(a.price));
          break;
        case SortType.nameAZ:
          _filteredProducts.sort((a, b) => a.name.compareTo(b.name));
          break;
        case SortType.nameZA:
          _filteredProducts.sort((a, b) => b.name.compareTo(a.name));
          break;
      }
    });
  }

  Map<String, List<ProductModel>> get _groupedProducts {
    Map<String, List<ProductModel>> groups = {};
    for (var product in _filteredProducts) {
      if (!groups.containsKey(product.category)) {
        groups[product.category] = [];
      }
      groups[product.category]!.add(product);
    }
    return groups;
  }

  bool _ensureLoggedIn(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.userId.isEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Yêu cầu đăng nhập"),
          content: const Text("Bạn cần đăng nhập tài khoản để thực hiện chức năng mua sắm và xem lịch sử."),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Để sau")),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                );
              },
              child: const Text("Đăng nhập ngay"),
            ),
          ],
        ),
      );
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    final bool isGuest = auth.userId.isEmpty;
    final groupedData = _groupedProducts;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F12) : const Color(0xFFF2F2F7),
      body: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: RefreshIndicator(
          onRefresh: _fetchData,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar.large(
                backgroundColor: Colors.transparent,
                title: Text(
                  "Sản phẩm",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                actions: [
                  // 1. NÚT ĐĂNG NHẬP (LẤN CHỖ CỦA LỊCH SỬ & GIỎ HÀNG KHI LÀ KHÁCH)
                  if (isGuest)
                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                              (route) => false,
                        ),
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const Text("Đăng nhập", style: TextStyle(fontWeight: FontWeight.bold)),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green.withOpacity(isDark ? 0.2 : 0.1),
                          foregroundColor: isDark ? Colors.green.shade300 : Colors.green.shade700,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),

                  // 2. NÚT LỊCH SỬ (CHỈ HIỆN KHI ĐÃ ĐĂNG NHẬP)
                  if (!isGuest)
                    IconButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen())),
                      icon: const Icon(Icons.receipt_long_rounded),
                      tooltip: "Lịch sử đơn hàng",
                      style: IconButton.styleFrom(backgroundColor: colorScheme.surfaceContainerHighest),
                    ),
                  if (!isGuest) const SizedBox(width: 4),

                  // 3. NÚT GIỎ HÀNG (CHỈ HIỆN KHI ĐÃ ĐĂNG NHẬP)
                  if (!isGuest)
                    IconButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
                      style: IconButton.styleFrom(backgroundColor: colorScheme.surfaceContainerHighest),
                      icon: Badge(
                        label: Text("${cart.itemCount}"),
                        isLabelVisible: cart.itemCount > 0,
                        child: const Icon(Icons.shopping_bag_outlined),
                      ),
                    ),
                  const SizedBox(width: 4),

                  // 4. NÚT CÀI ĐẶT (LUÔN HIỆN)
                  IconButton(
                    onPressed: () => _showSettingsModal(context, themeProvider),
                    icon: const Icon(Icons.tune_rounded),
                    style: IconButton.styleFrom(backgroundColor: colorScheme.surfaceContainerHighest),
                  ),
                  const SizedBox(width: 12),
                ],
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: SearchBar(
                          controller: _searchController,
                          hintText: "Tìm tên điện thoại...",
                          leading: const Icon(Icons.search, color: Colors.grey),
                          elevation: WidgetStateProperty.all(0),
                          backgroundColor: WidgetStateProperty.all((isDark ? Colors.white : Colors.black).withOpacity(0.08)),
                          onChanged: (value) {
                            _searchQuery = value;
                            _applyFilterAndSort();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(color: colorScheme.primaryContainer, borderRadius: BorderRadius.circular(24)),
                        child: PopupMenuButton<SortType>(
                          icon: Icon(Icons.sort_rounded, color: colorScheme.onPrimaryContainer),
                          initialValue: _currentSort,
                          onSelected: (SortType result) {
                            _currentSort = result;
                            _applyFilterAndSort();
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(value: SortType.nameAZ, child: Text("Tên (A - Z)")),
                            const PopupMenuItem(value: SortType.nameZA, child: Text("Tên (Z - A)")),
                            const PopupMenuDivider(),
                            const PopupMenuItem(value: SortType.priceAsc, child: Text("Giá tăng dần ⬆")),
                            const PopupMenuItem(value: SortType.priceDesc, child: Text("Giá giảm dần ⬇")),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_isLoading)
                const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
              else
                for (var category in groupedData.keys) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                      child: Text(category.toUpperCase(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2, mainAxisSpacing: 16, crossAxisSpacing: 16, childAspectRatio: 0.72,
                      ),
                      delegate: SliverChildBuilderDelegate(
                            (context, index) {
                          final product = groupedData[category]![index];
                          return _buildProductCard(context, product);
                        },
                        childCount: groupedData[category]!.length,
                      ),
                    ),
                  ),
                ],
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettingsModal(BuildContext context, ThemeProvider themeProvider) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final bool isGuest = auth.userId.isEmpty;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Cài đặt nhanh", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),

              // 1. LỊCH SỬ MUA HÀNG (ẨN HOÀN TOÀN NẾU LÀ KHÁCH)
              if (!isGuest)
                ListTile(
                  leading: const Icon(Icons.receipt_long, color: Colors.blue),
                  title: const Text("Lịch sử mua hàng"),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen()));
                  },
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  tileColor: Colors.blue.withOpacity(0.1),
                ),
              if (!isGuest) const SizedBox(height: 12),

              // 2. CHẾ ĐỘ TỐI
              ListTile(
                leading: Icon(themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode),
                title: const Text("Chế độ tối (Dark Mode)"),
                trailing: Switch(
                  value: themeProvider.isDarkMode,
                  onChanged: (val) {
                    themeProvider.toggleTheme();
                    Navigator.pop(ctx);
                  },
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                tileColor: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
              ),
              const SizedBox(height: 12),

              // 3. NÚT ĐĂNG XUẤT (CHỈ HIỆN KHI ĐÃ LOGIN)
              if (!isGuest)
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text("Đăng xuất", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  onTap: () {
                    Navigator.pop(ctx);
                    context.read<AuthProvider>().logout();
                    context.read<CartProvider>().clearCart();
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginScreen()),
                          (route) => false,
                    );
                  },
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  tileColor: Colors.red.withOpacity(0.1),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSafeImage(String imageUrl) {
    if (imageUrl.isEmpty) return const Icon(Icons.image_not_supported_outlined, color: Colors.grey, size: 50);
    if (imageUrl.startsWith('http')) {
      return Image.network(imageUrl, fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image_outlined, color: Colors.grey, size: 50),
      );
    }
    return Image.file(File(imageUrl), fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => const Icon(Icons.error_outline, color: Colors.red, size: 50),
    );
  }

  Widget _buildProductCard(BuildContext context, ProductModel p) {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    bool isOutOfStock = p.stock <= 0;
    return M3GlassCard(
      child: Stack(
        children: [
          InkWell(
            onTap: isOutOfStock ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(product: p))),
            borderRadius: BorderRadius.circular(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Container(
                    width: double.infinity, padding: const EdgeInsets.all(16),
                    child: Hero(tag: 'p-${p.id}', child: _buildSafeImage(p.imageUrl)),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text(formatCurrency.format(p.price), style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!isOutOfStock)
            Positioned(
              bottom: 8, right: 8,
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                onPressed: () {
                  if (_ensureLoggedIn(context)) {
                    Provider.of<CartProvider>(context, listen: false).addItem(p);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}