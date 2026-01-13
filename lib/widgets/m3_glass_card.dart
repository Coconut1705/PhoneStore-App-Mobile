import 'dart:ui';
import 'package:flutter/material.dart';

class M3GlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;

  const M3GlassCard({
    super.key,
    required this.child,
    this.borderRadius = 28.0 // Chuẩn bo góc lớn của Material 3
  });

  @override
  Widget build(BuildContext context) {
    // Kiểm tra chế độ hiện tại của hệ thống
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        // Độ nhòe của lớp kính
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          decoration: BoxDecoration(
            // Màu nền thay đổi theo Light/Dark Mode để tối ưu thị giác
            color: isDark
                ? Colors.white.withOpacity(0.05)
                : Colors.black.withOpacity(0.03),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              // Viền kính siêu mảnh
              color: isDark
                  ? Colors.white.withOpacity(0.1)
                  : Colors.black.withOpacity(0.08),
              width: 0.8,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}