import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/m3_glass_card.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController _adminCodeController = TextEditingController();

  String selectedRole = "Customer";
  bool _isLoading = false;
  final String _secretAdminCode = "ADMIN123"; // Mã xác nhận Admin

  @override
  void dispose() {
    fullNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    _adminCodeController.dispose();
    super.dispose();
  }

  // Hiển thị hộp thoại xác minh nếu chọn quyền User (Nhân viên)
  void _showAdminVerificationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Row(
            children: [
              Icon(Icons.verified_user_rounded, color: Colors.blue),
              SizedBox(width: 10),
              Text("Xác minh nhân viên", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Vui lòng nhập mã xác nhận do Admin cung cấp để đăng ký quyền Nhân viên."),
              const SizedBox(height: 20),
              TextField(
                controller: _adminCodeController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: "Mã xác nhận",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.key_rounded),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => selectedRole = "Customer");
                _adminCodeController.clear();
                Navigator.pop(ctx);
              },
              child: const Text("Hủy bỏ"),
            ),
            FilledButton(
              onPressed: () {
                if (_adminCodeController.text.trim() == _secretAdminCode) {
                  Navigator.pop(ctx);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Mã không đúng!"), backgroundColor: Colors.redAccent),
                  );
                }
              },
              child: const Text("Xác nhận"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0A0A0A) : const Color(0xFFF5F5F7),
      extendBodyBehindAppBar: true,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: Stack(
        children: [
          _buildBackgroundDecor(colorScheme),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: M3GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("Tạo tài khoản mới", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 24),
                      _buildField(fullNameController, "Họ và tên", Icons.person_outline, context),
                      const SizedBox(height: 16),
                      _buildField(emailController, "Email đăng ký", Icons.alternate_email_rounded, context),
                      const SizedBox(height: 16),
                      _buildField(passwordController, "Mật khẩu", Icons.lock_outline_rounded, context, isObscure: true),
                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        value: selectedRole,
                        decoration: _inputStyle("Vai trò", Icons.admin_panel_settings_outlined, colorScheme),
                        items: ["Customer", "User"].map((role) =>
                            DropdownMenuItem(value: role, child: Text(role == "User" ? "Nhân viên (User)" : "Khách hàng (Customer)"))
                        ).toList(),
                        onChanged: (val) {
                          setState(() => selectedRole = val!);
                          if (val == "User") _showAdminVerificationDialog();
                        },
                      ),

                      const SizedBox(height: 32),

                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: FilledButton(
                          onPressed: _isLoading ? null : _handleRegister,
                          child: _isLoading
                              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text("Đăng ký ngay", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleRegister() async {
    // 1. Kiểm tra đầu vào
    if (fullNameController.text.isEmpty || emailController.text.isEmpty || passwordController.text.isEmpty) {
      _showMsg("Vui lòng nhập đủ các thông tin", Colors.orangeAccent);
      return;
    }

    // 2. Kiểm tra mã Admin nếu đăng ký User
    if (selectedRole == "User" && _adminCodeController.text.trim() != _secretAdminCode) {
      _showMsg("Bạn không có quyền đăng ký vai trò này!", Colors.redAccent);
      return;
    }

    setState(() => _isLoading = true);

    final result = await context.read<AuthProvider>().register(
      emailController.text.trim(),
      passwordController.text.trim(),
      fullNameController.text.trim(),
      selectedRole,
    );

    if (mounted) setState(() => _isLoading = false);

    if (result["success"]) {
      _showMsg("Đăng ký thành công!", Colors.green);
      if (mounted) Navigator.pop(context);
    } else {
      _showMsg(result["message"] ?? "Đăng ký thất bại", Colors.redAccent);
    }
  }

  void _showMsg(String msg, Color? color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating),
    );
  }

  InputDecoration _inputStyle(String label, IconData icon, ColorScheme colorScheme) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.3),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, BuildContext ctx, {bool isObscure = false}) {
    return TextField(
      controller: ctrl,
      obscureText: isObscure,
      decoration: _inputStyle(label, icon, Theme.of(ctx).colorScheme),
    );
  }

  Widget _buildBackgroundDecor(ColorScheme colorScheme) {
    return Stack(
      children: [
        Positioned(top: -50, left: -50, child: CircleAvatar(radius: 100, backgroundColor: colorScheme.primary.withOpacity(0.1))),
        Positioned(bottom: -50, right: -50, child: CircleAvatar(radius: 120, backgroundColor: colorScheme.secondary.withOpacity(0.08))),
      ],
    );
  }
}