import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:event_ticket_app/features/home/screens/main_screen.dart';

class PaymentSuccessScreen extends StatelessWidget {
  final String eventTitle;

  const PaymentSuccessScreen({super.key, required this.eventTitle});

  @override
  Widget build(BuildContext context) {
    const primaryAmethyst = Color(0xFF7C3AED);
    const textPrimary = Color(0xFF0F172A);
    const textSecondary = Color(0xFF475569);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Color(0xFFD1FAE5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF059669),
                  size: 100,
                ),
              ),
              const SizedBox(height: 30),
              const Text(
                "Đăng ký thành công!",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Bạn đã đăng ký tham gia sự kiện\n\"$eventTitle\" thành công.",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Vé điện tử (mã QR) đã được tạo. Bạn có thể kiểm tra ở trang \"Vé của tôi\" hoặc trong email xác nhận.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF94A3B8),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Get.offAll(() => const MainScreen()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryAmethyst,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    "Quay về trang chủ",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
