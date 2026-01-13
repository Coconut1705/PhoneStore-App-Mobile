import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

// 1. IMPORT CÁC PROVIDER
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/cart_provider.dart';

// 2. IMPORT CÁC MÀN HÌNH
import 'screens/login_screen.dart';
import 'screens/customer_home_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/user_dashboard_screen.dart';

/// --- CLASS FIX LỖI CHỨNG CHỈ SSL (QUAN TRỌNG NHẤT) ---
/// Class này giúp App bỏ qua lỗi bảo mật khi kết nối Conveyor Cloud/Localhost
class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) {
        // Luôn trả về true để chấp nhận mọi chứng chỉ
        return true;
      };
  }
}

void main() {
  // Kích hoạt fix lỗi SSL ngay khi App khởi động
  // NẾU THIẾU DÒNG NÀY SẼ BỊ LỖI CONNECTION CLOSED
  HttpOverrides.global = MyHttpOverrides();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'Phone Store Modern',
      debugShowCheckedModeBanner: false,

      // --- CẤU HÌNH THEME ---
      themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,

      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: const Color(0xFF6750A4),
        textTheme: GoogleFonts.outfitTextTheme(),
      ),

      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFFD0BCFF),
        scaffoldBackgroundColor: const Color(0xFF0F0F12),
        textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
      ),

      // Điều hướng người dùng
      home: const AuthWrapper(),
    );
  }
}

/// --- BỘ ĐIỀU PHỐI PHÂN QUYỀN (AuthWrapper) ---
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    // Kiểm tra trạng thái đăng nhập
    if (!authProvider.isAuthenticated) {
      return const LoginScreen();
    }

    // Kiểm tra Role để chuyển hướng
    String userRole = authProvider.user?.role ?? "Customer";

    switch (userRole) {
      case "Admin":
        return const AdminDashboardScreen();
      case "User":
        return const UserDashboardScreen();
      case "Customer":
      default:
        return const CustomerHomeScreen();
    }
  }
}