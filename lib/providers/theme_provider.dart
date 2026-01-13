import 'package:flutter/material.dart';

class ThemeProvider with ChangeNotifier {
  // Mặc định là Dark Mode như bạn mong muốn
  ThemeMode _themeMode = ThemeMode.dark;

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  // Hàm đảo ngược chế độ giao diện
  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners(); // Thông báo cho toàn App cập nhật lại giao diện
  }
}