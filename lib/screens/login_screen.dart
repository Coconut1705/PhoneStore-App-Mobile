import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/cart_provider.dart';
import '../widgets/m3_glass_card.dart';
import 'register_screen.dart';
import 'customer_home_screen.dart';
import 'user_dashboard_screen.dart';
import 'admin_dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController forgotEmailController = TextEditingController(); // Controller cho quên mật khẩu

  bool _isLoading = false;
  bool _isObscure = true;

  Set<String> _selectedLanguage = {'vi'};

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    forgotEmailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F12) : const Color(0xFFF2F2F7),
      body: Stack(
        children: [
          _buildBackgroundDecor(colorScheme),

          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: IconButton.filledTonal(
                  onPressed: () => _showSettingsPanel(context),
                  icon: const Icon(Icons.tune_rounded, size: 20),
                ),
              ),
            ),
          ),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildBranding(colorScheme, textTheme),

                  const SizedBox(height: 24),

                  M3GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "Chào mừng trở lại",
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                              fontSize: 20,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Đăng nhập để tiếp tục mua sắm",
                            style: textTheme.bodyMedium?.copyWith(color: Colors.grey, fontSize: 13),
                          ),
                          const SizedBox(height: 24),

                          _buildModernTextField(
                            controller: emailController,
                            label: "Email",
                            icon: Icons.alternate_email_rounded,
                            context: context,
                          ),
                          const SizedBox(height: 12),

                          _buildModernTextField(
                            controller: passwordController,
                            label: "Mật khẩu",
                            icon: Icons.lock_outline_rounded,
                            isObscure: _isObscure,
                            context: context,
                            suffixIcon: IconButton(
                              icon: Icon(_isObscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                              onPressed: () => setState(() => _isObscure = !_isObscure),
                            ),
                          ),

                          // NÚT QUÊN MẬT KHẨU ĐÃ ĐƯỢC KÍCH HOẠT
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => _showForgotPasswordSheet(context),
                              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                              child: const Text("Quên mật khẩu?", style: TextStyle(fontSize: 12)),
                            ),
                          ),

                          const SizedBox(height: 12),

                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                elevation: 0,
                              ),
                              onPressed: _isLoading ? null : _handleLogin,
                              child: _isLoading
                                  ? const SizedBox(
                                width: 20, height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                                  : const Text("XÁC NHẬN", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                            ),
                          ),

                          const SizedBox(height: 8),

                          TextButton(
                            onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const RegisterScreen())
                            ),
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                            child: RichText(
                              text: TextSpan(
                                  text: "Chưa có tài khoản? ",
                                  style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 13),
                                  children: [
                                    TextSpan(
                                        text: "Đăng ký ngay",
                                        style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold)
                                    ),
                                  ]
                              ),
                            ),
                          ),

                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8.0),
                            child: Divider(height: 1),
                          ),

                          InkWell(
                            onTap: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (_) => const CustomerHomeScreen()),
                              );
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(isDark ? 0.12 : 0.06),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.green.withOpacity(0.15)),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        "Vào Shop",
                                        style: TextStyle(
                                          color: isDark ? Colors.green.shade300 : Colors.green.shade700,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        color: isDark ? Colors.green.shade300 : Colors.green.shade700,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                  Text(
                                    "Tôi sẽ đăng nhập khi mua hàng sau",
                                    style: TextStyle(
                                      color: isDark ? Colors.green.shade200 : Colors.green.shade600,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- HÀM HIỂN THỊ MODAL QUÊN MẬT KHẨU ---
  void _showForgotPasswordSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 24),
              const Icon(Icons.lock_reset_rounded, size: 48, color: Colors.blue),
              const SizedBox(height: 16),
              const Text("Quên mật khẩu?", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                "Nhập email bạn đã đăng ký, chúng tôi sẽ gửi hướng dẫn khôi phục mật khẩu cho bạn.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 24),
              _buildModernTextField(
                controller: forgotEmailController,
                label: "Email khôi phục",
                icon: Icons.email_outlined,
                context: context,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: () => _handleResetPassword(context),
                  child: const Text("Gửi mã xác nhận", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- LOGIC XỬ LÝ QUÊN MẬT KHẨU ---
  Future<void> _handleResetPassword(BuildContext context) async {
    final email = forgotEmailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showSnackBar("Vui lòng nhập đúng định dạng Email", Colors.orangeAccent);
      return;
    }

    Navigator.pop(context); // Đóng sheet

    // Giả lập gọi API (Bạn có thể gọi Provider tại đây sau)
    _showSnackBar("Đang gửi yêu cầu khôi phục...", Colors.blue);
    await Future.delayed(const Duration(seconds: 2));

    _showSnackBar("Đã gửi! Vui lòng kiểm tra hộp thư của bạn.", Colors.green);
    forgotEmailController.clear();
  }

  // --- CÁC WIDGET BỔ TRỢ ---
  Widget _buildBranding(ColorScheme colorScheme, TextTheme textTheme) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withOpacity(0.3),
            shape: BoxShape.circle,
            border: Border.all(color: colorScheme.primary.withOpacity(0.15), width: 1.5),
          ),
          child: Icon(Icons.phone_iphone_rounded, size: 48, color: colorScheme.primary),
        ),
        const SizedBox(height: 12),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              color: colorScheme.onSurface,
              fontSize: 22,
            ),
            children: [
              const TextSpan(text: "UNCOVER\n"),
              TextSpan(
                text: "PHONE STORE",
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: colorScheme.primary,
                  letterSpacing: 6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handleLogin() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      _showSnackBar("Vui lòng điền đầy đủ thông tin", Colors.orangeAccent);
      return;
    }
    setState(() => _isLoading = true);
    final authProvider = context.read<AuthProvider>();
    final cartProvider = context.read<CartProvider>();
    try {
      final success = await authProvider.login(emailController.text.trim(), passwordController.text.trim());
      if (!mounted) return;
      if (success) {
        await cartProvider.fetchCart(authProvider.userId);
        if (!mounted) return;
        final role = authProvider.user?.role ?? "Customer";
        if (role == "Admin") Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AdminDashboardScreen()));
        else if (role == "User") Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const UserDashboardScreen()));
        else Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CustomerHomeScreen()));
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
          _showSnackBar("Email hoặc mật khẩu không chính xác", Colors.redAccent);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnackBar("Lỗi kết nối hệ thống", Colors.redAccent);
      }
    }
  }

  void _showSettingsPanel(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        return StatefulBuilder(
            builder: (context, setModalState) {
              final themeProvider = Provider.of<ThemeProvider>(context);
              return Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Cài đặt & Giao diện", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text("Chế độ tối", style: TextStyle(fontWeight: FontWeight.w600)),
                      secondary: Icon(themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode),
                      value: themeProvider.isDarkMode,
                      onChanged: (value) => themeProvider.toggleTheme(),
                    ),
                    const Divider(height: 24),
                    const Text("Ngôn ngữ", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'vi', label: Text('Tiếng Việt'), icon: Icon(Icons.language)),
                          ButtonSegment(value: 'en', label: Text('English'), icon: Icon(Icons.translate)),
                        ],
                        selected: _selectedLanguage,
                        onSelectionChanged: (Set<String> newSelection) => setState(() => _selectedLanguage = newSelection),
                      ),
                    ),
                  ],
                ),
              );
            }
        );
      },
    );
  }

  void _showSnackBar(String message, Color? bgColor) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: bgColor, behavior: SnackBarBehavior.floating));
  }

  Widget _buildBackgroundDecor(ColorScheme colorScheme) {
    return Stack(
      children: [
        Positioned(top: -60, right: -60, child: CircleAvatar(radius: 130, backgroundColor: colorScheme.primary.withOpacity(0.08))),
        Positioned(bottom: -80, left: -80, child: CircleAvatar(radius: 150, backgroundColor: colorScheme.secondary.withOpacity(0.05))),
      ],
    );
  }

  Widget _buildModernTextField({required TextEditingController controller, required String label, required IconData icon, required BuildContext context, bool isObscure = false, Widget? suffixIcon}) {
    final colorScheme = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      obscureText: isObscure,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.3),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: colorScheme.primary.withOpacity(0.5))),
      ),
    );
  }
}