import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../config/APIConfig.dart';
import '../models/product_model.dart';

class ApiService {
  // --- AUTH ---
  Future<http.Response> login(String email, String password) async {
    return await http.post(
      Uri.parse(APIConfig.loginEndpoint),
      headers: APIConfig.getHeaders(null),
      body: jsonEncode({"email": email, "password": password}),
    );
  }

  Future<http.Response> register({required String email, required String password, required String fullName, String role = "Customer"}) async {
    return await http.post(
      Uri.parse(APIConfig.registerEndpoint),
      headers: APIConfig.getHeaders(null),
      body: jsonEncode({"email": email, "password": password, "fullName": fullName, "role": role}),
    );
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final url = Uri.parse('${APIConfig.baseUrl}/Auth/users');
    try {
      final response = await http.get(url, headers: APIConfig.getHeaders(null));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      print("Lỗi lấy danh sách users: $e");
      return [];
    }
  }

  Future<bool> deleteUser(String userId, String? token) async {
    final url = Uri.parse('${APIConfig.baseUrl}/Auth/users/$userId');
    try {
      final response = await http.delete(url, headers: APIConfig.getHeaders(token));
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print("Lỗi xóa user: $e");
      return false;
    }
  }

  // Xác thực mật khẩu
  Future<bool> verifyPassword(String password, String? token) async {
    final url = Uri.parse('${APIConfig.baseUrl}/Auth/verify-password');
    try {
      final response = await http.post(
        url,
        headers: APIConfig.getHeaders(token),
        body: jsonEncode(password),
      );
      return response.statusCode == 200;
    } catch (e) {
      print("Lỗi verify: $e");
      return false;
    }
  }

  // [SỬA LẠI] Cập nhật Role gửi JSON Object {"role": "..."}
  Future<bool> updateUserRole(String userId, String newRole, String? token) async {
    final url = Uri.parse('${APIConfig.baseUrl}/Auth/users/$userId/role');
    try {
      final response = await http.put(
        url,
        headers: APIConfig.getHeaders(token),
        body: jsonEncode({"role": newRole}), // Gửi Object JSON an toàn
      );
      return response.statusCode == 200;
    } catch (e) {
      print("Lỗi update role: $e");
      return false;
    }
  }

  // --- PRODUCTS ---
  Future<List<ProductModel>> getProducts() async {
    final response = await http.get(Uri.parse(APIConfig.productsEndpoint), headers: APIConfig.getHeaders(null));
    if (response.statusCode == 200) {
      List body = jsonDecode(response.body);
      return body.map((item) => ProductModel.fromJson(item)).toList();
    }
    throw Exception("Lỗi tải sản phẩm");
  }

  Future<bool> createProduct(ProductModel product, String? token) async {
    final response = await http.post(
      Uri.parse(APIConfig.productsEndpoint),
      headers: APIConfig.getHeaders(token),
      body: jsonEncode(product.toJson()),
    );
    return response.statusCode == 201 || response.statusCode == 200;
  }

  Future<bool> updateProduct(ProductModel product, String? token) async {
    final response = await http.put(
      Uri.parse("${APIConfig.productsEndpoint}/${product.id}"),
      headers: APIConfig.getHeaders(token),
      body: jsonEncode(product.toJson()),
    );
    return response.statusCode == 204 || response.statusCode == 200;
  }

  Future<bool> deleteProduct(int id, String? token) async {
    final response = await http.delete(
      Uri.parse(APIConfig.deleteProductEndpoint(id)),
      headers: APIConfig.getHeaders(token),
    );
    return response.statusCode == 204 || response.statusCode == 200;
  }

  // --- UPLOAD ---
  Future<String?> uploadImage(File imageFile, String? token) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse(APIConfig.uploadEndpoint));
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('file', imageFile.path, contentType: MediaType('image', 'jpeg')));
      var response = await http.Response.fromStream(await request.send());
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        return data['url'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // --- ORDER ---
  Future<bool> createOrder(Map<String, dynamic> orderData, String? token) async {
    try {
      final url = "${APIConfig.baseUrl}/Orders";
      final response = await http.post(
        Uri.parse(url),
        headers: APIConfig.getHeaders(token),
        body: jsonEncode(orderData),
      );
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}