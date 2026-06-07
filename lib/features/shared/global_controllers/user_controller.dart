import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:event_ticket_app/features/profile/services/profile_service.dart';

/// Controller reactive cho thông tin người dùng.
/// Tất cả màn hình dùng [email], [userName], [role] sẽ tự cập nhật
/// khi gọi [loadProfile()].
///
/// Lưu ý: [loadProfile()] không được gọi tự động khi khởi tạo vì
/// controller khởi động trước khi login (chưa có token). Cần gọi
/// tường minh sau khi login và khi vào tab Profile.
class UserController extends GetxController {
  // ── Observable state ────────────────────────────────────────────────────
  final RxString email = ''.obs;
  final RxString userName = ''.obs;
  final RxString role = ''.obs;
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;

  /// Tải thông tin profile từ API và cập nhật state reactive.
  Future<void> loadProfile() async {
    try {
      isLoading.value = true;
      hasError.value = false;

      final data = await ProfileService.getProfileMap();

      email.value = (data['email'] as String?) ?? '';
      userName.value = (data['username'] as String?) ?? '';
      role.value = (data['role'] as String?) ?? '';
    } catch (e) {
      debugPrint('[UserController] loadProfile() error: $e');
      hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }
}
