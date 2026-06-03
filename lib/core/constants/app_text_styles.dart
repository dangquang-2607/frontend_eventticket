import 'package:flutter/material.dart';
import 'app_colors.dart';

/// TextStyle constants dùng chung toàn app.
/// Tránh lặp lại TextStyle inline trong mỗi widget.
class AppTextStyles {
  AppTextStyles._();

  // ── Display / Heading ──────────────────────────────────────────────────────
  static const TextStyle displayLg = TextStyle(
    fontSize: 28.0,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static const TextStyle displayMd = TextStyle(
    fontSize: 24.0,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static const TextStyle headingLg = TextStyle(
    fontSize: 20.0,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static const TextStyle headingMd = TextStyle(
    fontSize: 18.0,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static const TextStyle headingSm = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  // ── Body ──────────────────────────────────────────────────────────────────
  static const TextStyle bodyLg = TextStyle(
    fontSize: 16.0,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyMd = TextStyle(
    fontSize: 15.0,
    color: AppColors.textPrimary,
    height: 1.5,
  );

  static const TextStyle bodySm = TextStyle(
    fontSize: 14.0,
    color: AppColors.textPrimary,
  );

  // ── Label / Caption ───────────────────────────────────────────────────────
  static const TextStyle labelMd = TextStyle(
    fontSize: 14.0,
    color: AppColors.textSecondary,
  );

  static const TextStyle labelSm = TextStyle(
    fontSize: 13.0,
    color: AppColors.textSecondary,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12.0,
    color: AppColors.textSecondary,
  );

  // ── AppBar Title ──────────────────────────────────────────────────────────
  static const TextStyle appBarTitle = TextStyle(
    color: AppColors.textPrimary,
    fontWeight: FontWeight.bold,
    fontSize: 18.0,
  );

  // ── Button ────────────────────────────────────────────────────────────────
  static const TextStyle buttonLg = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  );

  static const TextStyle buttonMd = TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  // ── Secondary variants ────────────────────────────────────────────────────
  static const TextStyle bodyLgSecondary = TextStyle(
    fontSize: 16.0,
    color: AppColors.textSecondary,
  );

  static const TextStyle bodyMdSecondary = TextStyle(
    fontSize: 15.0,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static const TextStyle bodySmSecondary = TextStyle(
    fontSize: 14.0,
    color: AppColors.textSecondary,
  );
}
