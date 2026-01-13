import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/cart_item_model.dart';
import '../models/product_model.dart';
import '../config/APIConfig.dart';

class CartProvider with ChangeNotifier {
  final String baseUrl = APIConfig.baseUrl;

  List<CartItem> _items = [];
  String? _userId;

  List<CartItem> get items => _items;

  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get totalAmount => _items.fold(0, (sum, item) => sum + (item.product.price * item.quantity));

  // Header chuẩn
  Map<String, String> get _headers {
    return {
      'Content-Type': 'application/json',
      ...?APIConfig.getHeaders(null),
    };
  }

  // 1. TẢI GIỎ HÀNG
  Future<void> fetchCart(String userId) async {
    _userId = userId;
    if (userId.isEmpty) {
      _items = [];
      notifyListeners();
      return;
    }

    try {
      final response = await http.get(Uri.parse('$baseUrl/Cart/$userId'));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _items = data.map((json) {
          if (json['product'] == null) return null;
          return CartItem(
            product: ProductModel.fromJson(json['product']),
            quantity: json['quantity'],
          );
        }).whereType<CartItem>().toList();
      } else {
        _items = [];
      }
      notifyListeners();
    } catch (e) {
      print("❌ Exception fetchCart: $e");
      _items = [];
      notifyListeners();
    }
  }

  // 2. THÊM SẢN PHẨM (FIX LỖI 400: GỬI KÈM PRODUCT OBJECT)
  Future<void> addItem(ProductModel product, {int quantity = 1}) async {
    // Update Local
    final index = _items.indexWhere((item) => item.product.id == product.id);
    if (index >= 0) {
      _items[index].quantity += quantity;
    } else {
      _items.add(CartItem(product: product, quantity: quantity));
    }
    notifyListeners();

    // Update Server
    if (_userId != null && _userId!.isNotEmpty) {
      try {
        final url = Uri.parse('$baseUrl/Cart/Add');

        // [FIX QUAN TRỌNG]: Backend đòi field "Product", ta gửi kèm luôn object product
        // Lưu ý: Nếu ProductModel của bạn có hàm toJson() thì dùng product.toJson()
        // Nếu chưa có, ta map thủ công các trường quan trọng để vượt qua Validate
        final body = jsonEncode({
          "userId": _userId,
          "productId": product.id,
          "quantity": quantity,
          "product": {
            "id": product.id,
            "name": product.name,
            "price": product.price,
            "imageUrl": product.imageUrl,
            "description": product.description, // Gửi các trường cơ bản
            "stock": product.stock,
            // Thêm các trường khác nếu Backend bắt buộc
          }
        });

        print("🚀 Đang gửi AddCart (kèm Product object): $body");

        final response = await http.post(url, headers: _headers, body: body);

        if (response.statusCode >= 200 && response.statusCode < 300) {
          print("✅ Server đã lưu thành công!");
        } else {
          print("❌ Lỗi Server: ${response.statusCode} - ${response.body}");
        }
      } catch (e) {
        print("❌ Lỗi kết nối AddCart: $e");
      }
    }
  }

  // 3. XÓA SẢN PHẨM
  Future<void> removeItem(dynamic productId) async {
    _items.removeWhere((item) => item.product.id == productId);
    notifyListeners();

    if (_userId != null && _userId!.isNotEmpty) {
      try {
        final url = Uri.parse('$baseUrl/Cart/Remove');
        final body = jsonEncode({
          "userId": _userId,
          "productId": productId,
        });

        await http.post(url, headers: _headers, body: body);
      } catch (e) {
        print("❌ Lỗi xóa item Server: $e");
      }
    }
  }

  // 4. GIẢM SỐ LƯỢNG (FIX LỖI 400 TƯƠNG TỰ)
  Future<void> removeSingleItem(dynamic productId) async {
    final index = _items.indexWhere((item) => item.product.id == productId);
    if (index < 0) return;

    // Lấy object product hiện tại để gửi lên server (vì server đòi Product field)
    final currentProduct = _items[index].product;

    if (_items[index].quantity > 1) {
      _items[index].quantity -= 1;
      notifyListeners();

      if (_userId != null && _userId!.isNotEmpty) {
        try {
          await http.post(
            Uri.parse('$baseUrl/Cart/Add'),
            headers: _headers,
            body: jsonEncode({
              "userId": _userId,
              "productId": productId,
              "quantity": -1,
              // [FIX]: Cũng phải gửi kèm Product ở đây
              "product": {
                "id": currentProduct.id,
                "name": currentProduct.name,
                "price": currentProduct.price,
                "imageUrl": currentProduct.imageUrl,
                "description": currentProduct.description,
                "stock": currentProduct.stock,
              }
            }),
          );
        } catch (e) {
          print("❌ Lỗi giảm số lượng Server: $e");
        }
      }
    } else {
      await removeItem(productId);
    }
  }

  // 5. XÓA SẠCH GIỎ
  Future<void> clearCart({bool syncServer = false}) async {
    if (syncServer && _userId != null && _userId!.isNotEmpty) {
      try {
        await http.delete(
            Uri.parse('$baseUrl/Cart/Clear/$_userId'),
            headers: _headers
        );
      } catch (e) {
        print("❌ Lỗi xóa sạch giỏ Server: $e");
      }
    }
    _items = [];
    notifyListeners();
  }
}