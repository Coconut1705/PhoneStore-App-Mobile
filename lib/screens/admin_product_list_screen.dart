import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/product_model.dart';
import '../providers/auth_provider.dart';
import '../widgets/m3_glass_card.dart';
import 'admin_product_form_screen.dart';
import '../config/APIConfig.dart';

class AdminProductListScreen extends StatefulWidget {
  const AdminProductListScreen({super.key});

  @override
  State<AdminProductListScreen> createState() => _AdminProductListScreenState();
}

// Enum định nghĩa các kiểu sắp xếp
enum ProductSortType { nameAZ, priceAsc, priceDesc, stockAsc, stockDesc }

class _AdminProductListScreenState extends State<AdminProductListScreen> {
  final ApiService _apiService = ApiService();

  // Biến dữ liệu & Trạng thái
  List<ProductModel> _products = [];
  bool _isLoading = true;

  // Biến cho Tìm kiếm & Sắp xếp
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();
  ProductSortType _currentSort = ProductSortType.nameAZ;

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchProducts() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final data = await _apiService.getProducts();
      if (mounted) {
        setState(() {
          _products = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Lỗi tải sản phẩm: $e")),
        );
      }
    }
  }

  // 1. LẤY TÊN HÃNG (Tùy chỉnh logic tại đây nếu Model của bạn khác)
  String _getBrandName(ProductModel p) {
    // CÁCH 1: Nếu trong ProductModel có trường 'brand'
    // return p.brand ?? "Khác";

    // CÁCH 2: Nếu trong ProductModel có trường 'category' thì dùng category làm hãng
    // return p.category ?? "Khác";

    // CÁCH 3 (Mặc định an toàn): Nếu không có trường nào, lấy chữ đầu tiên của Tên sản phẩm
    // Ví dụ: "iPhone 15" -> Hãng "iPhone" (hoặc logic tách chuỗi tùy ý)
    try {
      // Giả sử model bạn có brand, nếu lỗi hãy đổi sang dùng p.category hoặc p.name.split(' ')[0]
      // return p.brand ?? "Khác";

      // Tạm thời mình dùng logic lấy chữ cái đầu của tên nếu bạn chưa có field brand
      // Nếu bạn có field brand thật thì hãy bỏ comment dòng trên và xóa dòng dưới
      if (p.name.contains(" ")) {
        return p.name.split(" ")[0]; // Lấy chữ đầu tiên (VD: Samsung Galaxy -> Samsung)
      }
      return p.name;
    } catch (_) {
      return "Khác";
    }
  }

  // 2. LỌC & SẮP XẾP DỮ LIỆU
  List<ProductModel> _getFilteredAndSortedProducts() {
    // A. Lọc
    List<ProductModel> filtered = _products.where((p) {
      final query = _searchQuery.toLowerCase();
      final name = p.name.toLowerCase();
      final brand = _getBrandName(p).toLowerCase();
      return name.contains(query) || brand.contains(query);
    }).toList();

    // B. Sắp xếp
    filtered.sort((a, b) {
      switch (_currentSort) {
        case ProductSortType.priceAsc: return a.price.compareTo(b.price);
        case ProductSortType.priceDesc: return b.price.compareTo(a.price);
        case ProductSortType.stockAsc: return a.stock.compareTo(b.stock);
        case ProductSortType.stockDesc: return b.stock.compareTo(a.stock);
        case ProductSortType.nameAZ:
        default: return a.name.compareTo(b.name);
      }
    });

    return filtered;
  }

  // 3. GOM NHÓM THEO HÃNG
  Map<String, List<ProductModel>> _groupProductsByBrand(List<ProductModel> products) {
    Map<String, List<ProductModel>> grouped = {};
    for (var p in products) {
      String brand = _getBrandName(p);
      if (!grouped.containsKey(brand)) {
        grouped[brand] = [];
      }
      grouped[brand]!.add(p);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final token = authProvider.user?.token;
    final String role = authProvider.user?.role ?? "Customer";
    final bool isAdmin = role == "Admin";
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    // Lấy danh sách phẳng đã lọc
    final flatList = _getFilteredAndSortedProducts();
    // Gom nhóm danh sách đó
    final groupedProducts = _groupProductsByBrand(flatList);
    // Lấy danh sách tên hãng (Key) và sắp xếp A-Z
    final sortedBrands = groupedProducts.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Quản lý sản phẩm", style: TextStyle(fontWeight: FontWeight.bold)),
            if (!_isLoading)
              Text("${flatList.length} sản phẩm", style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        backgroundColor: Colors.transparent,
        actions: [
          PopupMenuButton<ProductSortType>(
            icon: const Icon(Icons.sort),
            tooltip: "Sắp xếp",
            onSelected: (val) => setState(() => _currentSort = val),
            itemBuilder: (ctx) => [
              const PopupMenuItem(value: ProductSortType.nameAZ, child: Row(children: [Icon(Icons.sort_by_alpha, size: 18), SizedBox(width: 8), Text("Tên: A -> Z")])),
              const PopupMenuItem(value: ProductSortType.priceAsc, child: Row(children: [Icon(Icons.arrow_upward, size: 18), SizedBox(width: 8), Text("Giá: Thấp -> Cao")])),
              const PopupMenuItem(value: ProductSortType.priceDesc, child: Row(children: [Icon(Icons.arrow_downward, size: 18), SizedBox(width: 8), Text("Giá: Cao -> Thấp")])),
              const PopupMenuItem(value: ProductSortType.stockAsc, child: Row(children: [Icon(Icons.inventory_2_outlined, size: 18), SizedBox(width: 8), Text("Kho: Ít -> Nhiều")])),
              const PopupMenuItem(value: ProductSortType.stockDesc, child: Row(children: [Icon(Icons.inventory, size: 18), SizedBox(width: 8), Text("Kho: Nhiều -> Ít")])),
            ],
          )
        ],
      ),

      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminProductFormScreen()));
          if (result == true) _fetchProducts();
        },
        label: const Text("Thêm máy"),
        icon: const Icon(Icons.add),
      )
          : null,

      body: RefreshIndicator(
        onRefresh: _fetchProducts,
        child: Column(
          children: [
            // THANH TÌM KIẾM
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: "Tìm tên sản phẩm, hãng...",
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(icon: const Icon(Icons.clear), onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = "");
                    FocusScope.of(context).unfocus();
                  }) : null,
                  filled: true,
                  fillColor: isDark ? Colors.grey.withOpacity(0.1) : Colors.grey[200],
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),

            // DANH SÁCH GOM NHÓM
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : flatList.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off, size: 60, color: Colors.grey.withOpacity(0.5)),
                    const SizedBox(height: 16),
                    Text(_searchQuery.isEmpty ? "Kho trống" : "Không tìm thấy kết quả"),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                itemCount: sortedBrands.length,
                itemBuilder: (context, index) {
                  final brandName = sortedBrands[index];
                  final productsInBrand = groupedProducts[brandName]!;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // TIÊU ĐỀ HÃNG (HEADER)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                        child: Row(
                          children: [
                            Icon(Icons.label_important_outline, size: 20, color: colorScheme.primary),
                            const SizedBox(width: 8),
                            Text(
                              "$brandName (${productsInBrand.length})",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // DANH SÁCH SẢN PHẨM CỦA HÃNG ĐÓ
                      ...productsInBrand.map((p) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: M3GlassCard(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  width: 60, height: 60,
                                  color: Colors.grey[200],
                                  child: Image.network(
                                    APIConfig.fixImageUrl(p.imageUrl),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.grey),
                                  ),
                                ),
                              ),
                              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Text("\$${p.price}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                      const SizedBox(width: 12),
                                      Text(
                                        "Kho: ${p.stock}",
                                        style: TextStyle(color: p.stock < 5 ? Colors.red : Colors.grey),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                                    onPressed: () async {
                                      final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => AdminProductFormScreen(product: p)));
                                      if (result == true) _fetchProducts();
                                    },
                                  ),
                                  if (isAdmin)
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      onPressed: () => _confirmDelete(context, p, token),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),

                      // Đường kẻ phân cách giữa các hãng (trừ hãng cuối cùng)
                      if (index < sortedBrands.length - 1)
                        Divider(color: Colors.grey.withOpacity(0.2), height: 30, thickness: 1),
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

  void _confirmDelete(BuildContext context, ProductModel p, String? token) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xác nhận xóa"),
        content: Text("Bạn có chắc chắn muốn xóa ${p.name}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy")),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              if (mounted) {
                showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
              }
              bool ok = await _apiService.deleteProduct(p.id, token);
              if (mounted) {
                Navigator.pop(context);
                if (ok) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã xóa sản phẩm thành công"), backgroundColor: Colors.green));
                  _fetchProducts();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi khi xóa sản phẩm"), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text("Xóa", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}