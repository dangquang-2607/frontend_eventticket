import 'package:event_ticket_app/features/auth/screens/login_screen.dart';
import 'package:event_ticket_app/features/profile/screens/change_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:event_ticket_app/core/constants/app_colors.dart';
import 'package:event_ticket_app/features/profile/screens/change_email_screen.dart';
import 'package:event_ticket_app/features/shared/global_controllers/user_controller.dart';
import 'my_tickets_screen.dart';
import 'invoices_screen.dart';
import 'package:event_ticket_app/features/shared/global_controllers/favorite_controller.dart';

class ProfileScreen extends StatefulWidget {
  final bool showBackButton;
  const ProfileScreen({super.key, this.showBackButton = true});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final box = GetStorage();
  // Dùng UserController reactive thay vì FutureBuilder
  late final UserController _userCtrl;

  @override
  void initState() {
    super.initState();
    final token = box.read("accessToken");
    if (token == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.offAll(() => const LoginScreen());
      });
      return;
    }
    _userCtrl = Get.find<UserController>();
    // Luôn refresh khi vào trang profile
    _userCtrl.loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Top Header Gradient Banner
                Container(
                  height: 220,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.elliptical(200, 40),
                    ),
                  ),
                ),
                if (widget.showBackButton)
                  Positioned(
                    top: 40,
                    left: 10,
                    child: IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                      ),
                      onPressed: () => Get.back(),
                    ),
                  ),
                Positioned(
                  top: 120,
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const CircleAvatar(
                          radius: 52,
                          backgroundImage: AssetImage(
                            'assets/images/avatar/user.png',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // ── Dùng Obx để auto-update khi UserController thay đổi ──
                      Obx(() {
                        if (_userCtrl.isLoading.value) {
                          return const SizedBox(
                            height: 60,
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                          );
                        }
                        if (_userCtrl.hasError.value) {
                          return Text(
                            "Lỗi tải thông tin",
                            style: TextStyle(
                              color: Colors.red.shade300,
                              fontSize: 15,
                            ),
                          );
                        }
                        return Column(
                          children: [
                            Text(
                              _userCtrl.userName.value.isNotEmpty
                                  ? _userCtrl.userName.value
                                  : 'Người dùng',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _userCtrl.email.value.isNotEmpty
                                  ? _userCtrl.email.value
                                  : 'Không có email',
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 130),

            // Sleek Profile Stats Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadowDark.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStat("Sự kiện", "12"),
                    _buildStatDivider(),
                    _buildStat("Sắp diễn ra", "3"),
                    _buildStatDivider(),
                    _buildStat("Theo dõi", "120"),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Profile Actions List
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadowDark.withValues(alpha: 0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildProfileMenuItem(
                      icon: Icons.person_outline_rounded,
                      title: "Chỉnh sửa hồ sơ",
                      color: AppColors.primary,
                      onTap: () async {
                        await Get.to(() => const ChangeEmailScreen());
                        // Reload để lấy email mới nhất từ API/DB
                        _userCtrl.loadProfile();
                      },
                    ),
                    _buildDivider(),
                    _buildProfileMenuItem(
                      icon: Icons.lock_open_rounded,
                      title: "Thay đổi mật khẩu",
                      color: AppColors.primaryDark,
                      onTap: () {
                        Get.to(() => const ChangePasswordScreen());
                      },
                    ),
                    _buildDivider(),
                    _buildProfileMenuItem(
                      icon: Icons.confirmation_number_outlined,
                      title: "Sự kiện của tôi",
                      color: const Color(0xFF0D9488),
                      onTap: () {
                        Get.to(() => const MyTicketsScreen());
                      },
                    ),
                    _buildDivider(),
                    _buildProfileMenuItem(
                      icon: Icons.receipt_long_outlined,
                      title: "Hóa đơn",
                      color: Colors.amber.shade700,
                      onTap: () {
                        Get.to(() => const InvoicesScreen());
                      },
                    ),
                    _buildDivider(),
                    _buildProfileMenuItem(
                      icon: Icons.logout_rounded,
                      title: "Đăng xuất",
                      color: const Color(0xFFEF4444),
                      isLogout: true,
                      onTap: () {
                        box.remove("accessToken");
                        box.remove("userName");
                        box.remove("role");
                        // Reset controller khi đăng xuất
                        _userCtrl.email.value = '';
                        _userCtrl.userName.value = '';
                        _userCtrl.role.value = '';
                        
                        // Xóa dữ liệu yêu thích
                        if (Get.isRegistered<FavoriteController>()) {
                          Get.find<FavoriteController>().clearData();
                        }
                        
                        Get.offAll(() => const LoginScreen());
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String title, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(title, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(height: 30, width: 1.2, color: AppColors.border);
  }

  Widget _buildDivider() {
    return const Divider(
      height: 1,
      color: AppColors.border,
      indent: 56,
      endIndent: 16,
    );
  }

  Widget _buildProfileMenuItem({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: isLogout ? const Color(0xFFEF4444) : AppColors.textPrimary,
          fontSize: 15,
        ),
      ),
      trailing: isLogout
          ? null
          : const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.textSecondary,
            ),
    );
  }
}
