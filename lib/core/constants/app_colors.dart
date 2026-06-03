import 'package:flutter/material.dart';

/// Hệ thống màu sắc tập trung — Royal Amethyst Light & Slate
///
/// Toàn bộ màu trong app phải được lấy từ class này.
/// Không hard-code Color(0xFF...) trực tiếp trong UI.
class AppColors {
  AppColors._(); // Ngăn khởi tạo

  // ── Brand / Primary ──────────────────────────────────────────────────────
  /// Tím amethyst chính — dùng cho buttons, icons, active elements
  static const Color primary = Color(0xFF7C3AED);

  /// Tím deep purple — dùng cho gradient, header
  static const Color primaryDark = Color(0xFF673AB7);

  /// Deep purple đậm nhất — dùng cho gradient cuối
  static const Color primaryDeepDark = Color(0xFF311B92);

  /// Tím nhạt — dùng cho background chip, badge
  static const Color primaryLight = Color(0xFFEDE9FE);

  /// Gradient chính của app (login background, header)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryDark, primaryDeepDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Blue Accent ───────────────────────────────────────────────────────────
  /// Xanh dương — dùng cho nút đặt vé (booking button)
  static const Color bookingBlue = Color(0xFF1A73E8);

  /// Xanh dương đậm hơn — dùng trong favorite card
  static const Color bookingBlueDark = Color(0xFF2563EB);

  // ── Background ────────────────────────────────────────────────────────────
  /// Background chính của toàn app (scaffold)
  static const Color background = Color(0xFFF8FAFC);

  /// Background của card, form, AppBar
  static const Color surface = Colors.white;

  // ── Text ─────────────────────────────────────────────────────────────────
  /// Text chính — tối đậm nhất
  static const Color textPrimary = Color(0xFF0F172A);

  /// Text thứ cấp — xám trung
  static const Color textSecondary = Color(0xFF475569);

  /// Text hint / placeholder — xám nhạt
  static const Color textHint = Color(0xFF94A3B8);

  /// Text tiêu đề tối (dùng trong event card)
  static const Color textDark = Color(0xFF1A1A2E);

  // ── Border ───────────────────────────────────────────────────────────────
  /// Border nhạt — dùng cho input, card
  static const Color border = Color(0xFFE2E8F0);

  /// Border disabled — xám nhạt hơn border
  static const Color borderDisabled = Color(0xFFCBD5E1);

  // ── Status ───────────────────────────────────────────────────────────────
  /// Thành công — xanh lá
  static const Color success = Color(0xFF16A34A);

  /// Cảnh báo — cam
  static const Color warning = Color(0xFFEA580C);

  /// Background cảnh báo nhạt
  static const Color warningBg = Color(0xFFFFF7ED);

  /// Lỗi — đỏ
  static const Color error = Colors.redAccent;

  // ── Neutral / Grey ───────────────────────────────────────────────────────
  /// Shadow tối — dùng cho box shadow
  static const Color shadowDark = Color(0xFF0F172A);

  /// Disabled button background
  static const Color disabledBg = Color(0xFFE2E8F0);

  /// Disabled button foreground
  static const Color disabledFg = Color(0xFF94A3B8);
}
