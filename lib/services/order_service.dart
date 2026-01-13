import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/cart_item_model.dart';
import '../config/APIConfig.dart';

class OrderService {
  final String baseUrl = APIConfig.baseUrl;

  // 1. Đặt hàng (Place Order)
  Future<Map<String, dynamic>?> placeOrder({
    required List<CartItem> items,
    required double totalAmount,
    String? userId,
    required String fullName,
    required String phone,
    required String address,
    required String paymentMethod,
  }) async {
    final url = Uri.parse('$baseUrl/Orders');

    final Map<String, dynamic> orderData = {
      "userId": userId ?? "",
      "fullName": fullName,
      "phoneNumber": phone,
      "address": address,
      "paymentMethod": paymentMethod,
      "totalAmount": totalAmount,
      "orderDate": DateTime.now().toIso8601String(),
      "status": "Pending",
      "items": items.map((item) => {
        "productId": item.product.id,
        "quantity": item.quantity,
        "price": item.product.price
      }).toList(),
    };

    try {
      final response = await http.post(
        url,
        headers: APIConfig.getHeaders(null),
        body: jsonEncode(orderData),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print("LỖI PLACE ORDER: $e");
      return null;
    }
  }

  // 2. Lấy danh sách đơn hàng (Get Orders)
  Future<List<Map<String, dynamic>>> getOrders({String? userId}) async {
    final url = Uri.parse('$baseUrl/Orders');
    try {
      final response = await http.get(url, headers: APIConfig.getHeaders(null));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final allOrders = data.map((e) => e as Map<String, dynamic>).toList();

        if (userId != null && userId.isNotEmpty) {
          return allOrders.where((order) {
            final String oId = (order['userId'] ?? order['UserId'] ?? "").toString();
            return oId == userId;
          }).toList();
        }
        return allOrders;
      }
      return [];
    } catch (e) {
      print("LỖI GET ORDERS: $e");
      return [];
    }
  }

  // 3. Cập nhật trạng thái đơn hàng (Duyệt/Hủy/Hoàn kho)
  Future<bool> updateOrderStatus(dynamic orderId, String newStatus) async {
    final url = Uri.parse('$baseUrl/Orders/update-status/$orderId');

    try {
      final response = await http.put(
        url,
        headers: APIConfig.getHeaders(null),
        body: jsonEncode({
          "status": newStatus,
        }),
      );

      return (response.statusCode >= 200 && response.statusCode < 300);
    } catch (e) {
      print("LỖI UPDATE ORDER: $e");
      return false;
    }
  }
}