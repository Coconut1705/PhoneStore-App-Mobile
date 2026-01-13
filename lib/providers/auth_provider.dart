import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider with ChangeNotifier {
  UserModel? _user;
  final ApiService _apiService = ApiService();

  UserModel? get user => _user;
  bool get isAuthenticated => _user != null;

  // Getter lấy UserId an toàn kiểu String (GUID)
  String get userId => _user?.id ?? "";

  Future<bool> login(String email, String password) async {
    try {
      final response = await _apiService.login(email, password);
      if (response.statusCode == 200) {
        final userData = jsonDecode(response.body);
        _user = UserModel.fromJson(userData);

        // --- LOG KIỂM TRA ID SAU KHI LOGIN ---
        print(">>> [AUTH] Đăng nhập thành công!");
        print(">>> [AUTH] ID nhận được: ${_user?.id}");

        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      print("Login error: $e");
      return false;
    }
  }

  Future<Map<String, dynamic>> register(String email, String password, String fullName, String role) async {
    try {
      final response = await _apiService.register(
        email: email, password: password, fullName: fullName, role: role,
      );
      if (response.statusCode == 200) {
        return {"success": true, "message": "Đăng ký thành công!"};
      }
      return {"success": false, "message": "Đăng ký thất bại"};
    } catch (e) {
      return {"success": false, "message": "Lỗi kết nối"};
    }
  }

  void logout() {
    _user = null;
    notifyListeners();
  }
}