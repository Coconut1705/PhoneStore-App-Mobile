import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';
import '../widgets/m3_glass_card.dart';
// Import config để xử lý link ảnh localhost -> online
import '../config/APIConfig.dart';

class AdminProductFormScreen extends StatefulWidget {
  final ProductModel? product;
  const AdminProductFormScreen({super.key, this.product});

  @override
  State<AdminProductFormScreen> createState() => _AdminProductFormScreenState();
}

class _AdminProductFormScreenState extends State<AdminProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name, _price, _desc, _stock;

  // Controller quản lý link ảnh (cho cả nhập tay và kết quả upload)
  late TextEditingController _imageUrlController;

  bool _isLoading = false;
  String? _selectedCategory;
  final List<String> _categories = ["iPhone", "Samsung", "Xiaomi", "Oppo", "Phụ kiện"];

  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.product?.name);
    _price = TextEditingController(text: widget.product?.price.toString());
    _desc = TextEditingController(text: widget.product?.description);
    _stock = TextEditingController(text: widget.product?.stock.toString());

    // 1. Xử lý link ảnh cũ (nếu có) để tránh lỗi localhost
    String initialUrl = widget.product?.imageUrl ?? "";
    if (initialUrl.isNotEmpty) {
      initialUrl = APIConfig.fixImageUrl(initialUrl);
    }
    _imageUrlController = TextEditingController(text: initialUrl);

    _selectedCategory = widget.product?.category;
  }

  // --- LOGIC: Chọn ảnh và Tự động chuyển sang JPG ---
  Future<void> _pickAndUploadImage(String? token) async {
    // 2. Cấu hình image_picker để convert ảnh HEIF/PNG to JPG
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,     // Nén ảnh nhẹ (90%)
      maxWidth: 1920,       // Giới hạn chiều rộng
      maxHeight: 1920,      // Giới hạn chiều cao
      // Lưu ý: Khi đặt maxWidth/maxHeight, Android sẽ tự động tạo file cache dạng .jpg
    );

    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path); // Hiển thị ảnh local ngay lập tức
        _isLoading = true;
      });

      // Gọi API Upload
      String? uploadedUrl = await ApiService().uploadImage(_imageFile!, token);

      if (mounted) {
        setState(() {
          _isLoading = false;
          if (uploadedUrl != null) {
            // 3. Backend trả về link, ta dùng hàm fixImageUrl để đảm bảo nó là link online
            // (Đồng bộ với việc Backend đã ép đuôi .jpg ở bước trước)
            _imageUrlController.text = APIConfig.fixImageUrl(uploadedUrl);

            // Xóa file local để App chuyển sang dùng NetworkImage
            _imageFile = null;
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi Upload ảnh!")));
            // Nếu lỗi, giữ nguyên _imageFile để người dùng biết đã chọn ảnh nhưng up lỗi
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final token = authProvider.user?.token;
    final role = authProvider.user?.role ?? "Customer";
    final bool isAdmin = role == "Admin";
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(widget.product == null ? "Thêm sản phẩm" : "Sửa sản phẩm")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: M3GlassCard(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // 1. KHUNG XEM ẢNH (Preview)
                  _buildImagePreview(colorScheme),
                  const SizedBox(height: 16),

                  // 2. Ô NHẬP LINK + NÚT UPLOAD (Chỉ Admin thấy)
                  if (isAdmin)
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _imageUrlController,
                            decoration: InputDecoration(
                              labelText: "Link hình ảnh",
                              prefixIcon: const Icon(Icons.link),
                              suffixIcon: _imageUrlController.text.isNotEmpty
                                  ? IconButton(onPressed: (){ setState(() {_imageUrlController.clear();}); }, icon: const Icon(Icons.clear))
                                  : null,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            // Khi gõ tay, cập nhật lại giao diện để load ảnh preview
                            onChanged: (val) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          onPressed: () => _pickAndUploadImage(token),
                          icon: _isLoading
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.upload_file),
                          tooltip: "Tải ảnh từ máy",
                        )
                      ],
                    ),

                  const SizedBox(height: 24),

                  _buildInput(_name, "Tên sản phẩm", Icons.phone_android, enabled: isAdmin),
                  _buildInput(_price, "Giá (VNĐ)", Icons.attach_money, isNum: true, enabled: isAdmin),
                  _buildCategoryDropdown(colorScheme, isAdmin),
                  const SizedBox(height: 16),
                  _buildInput(_stock, "Số lượng", Icons.inventory_2_outlined, isNum: true, enabled: true),
                  _buildInput(_desc, "Mô tả", Icons.description_outlined, maxLines: 3, enabled: isAdmin),

                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity, height: 56,
                    child: FilledButton(
                      onPressed: _isLoading ? null : () => _handleSave(token),
                      child: const Text("Lưu thông tin"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Logic hiển thị ảnh: Ưu tiên File Local > Link Online > Placeholder
  Widget _buildImagePreview(ColorScheme colorScheme) {
    ImageProvider? imageProvider;

    if (_imageFile != null) {
      // Đang chọn file từ máy (chưa upload xong hoặc đang chọn)
      imageProvider = FileImage(_imageFile!);
    } else if (_imageUrlController.text.isNotEmpty) {
      // Đã có link (nhập tay hoặc upload xong)
      imageProvider = NetworkImage(_imageUrlController.text);
    }

    return Container(
      width: double.infinity, height: 200,
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.outline.withOpacity(0.3)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: imageProvider != null
            ? Image(
          image: imageProvider,
          fit: BoxFit.contain,
          errorBuilder: (c, e, s) => Container(
            alignment: Alignment.center,
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.broken_image, size: 40, color: Colors.grey),
                Text("Không tải được ảnh", style: TextStyle(color: Colors.grey, fontSize: 12))
              ],
            ),
          ),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(child: CircularProgressIndicator());
          },
        )
            : const Center(
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [Icon(Icons.image_outlined, size: 50, color: Colors.grey), SizedBox(height: 8), Text("Chưa có ảnh")]
          ),
        ),
      ),
    );
  }

  Widget _buildInput(TextEditingController ctrl, String label, IconData icon, {bool isNum = false, int maxLines = 1, required bool enabled}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        enabled: enabled,
        keyboardType: isNum ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          filled: !enabled,
          fillColor: enabled ? Colors.transparent : Colors.grey.withOpacity(0.05),
        ),
        validator: (v) => v!.isEmpty ? "Nhập thông tin" : null,
      ),
    );
  }

  Widget _buildCategoryDropdown(ColorScheme colorScheme, bool canEdit) {
    return DropdownButtonFormField<String>(
      value: _categories.contains(_selectedCategory) ? _selectedCategory : null,
      onChanged: canEdit ? (val) => setState(() => _selectedCategory = val) : null,
      decoration: InputDecoration(
        labelText: "Danh mục", prefixIcon: const Icon(Icons.category_outlined),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        filled: true,
        fillColor: canEdit ? colorScheme.surfaceVariant.withOpacity(0.1) : Colors.grey.withOpacity(0.05),
      ),
      items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
      validator: (v) => v == null ? "Chọn danh mục" : null,
    );
  }

  Future<void> _handleSave(String? token) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    String finalUrl = _imageUrlController.text;

    final p = ProductModel(
      id: widget.product?.id ?? 0,
      name: _name.text,
      price: double.tryParse(_price.text) ?? 0.0,
      description: _desc.text,
      imageUrl: finalUrl,
      category: _selectedCategory ?? "",
      stock: int.tryParse(_stock.text) ?? 0,
    );

    bool ok = widget.product == null
        ? await ApiService().createProduct(p, token)
        : await ApiService().updateProduct(p, token);

    setState(() => _isLoading = false);

    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lưu thành công!")));
      Navigator.pop(context, true);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi khi lưu sản phẩm")));
    }
  }
}