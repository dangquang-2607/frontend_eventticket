import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:event_ticket_app/features/events/controllers/payment_controller.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';

class Step4VietQrCode extends StatelessWidget {
  final PaymentController controller;

  const Step4VietQrCode({super.key, required this.controller});

  static const Color primaryAmethyst = Color(0xFF7C3AED);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color cardColor = Colors.white;

  Widget _buildBankDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: textSecondary, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final invoiceCode = controller.createdInvoiceCode ?? "STK";
      final finalPrice = controller.checkoutTotalFinal;
      final qrUrl = "https://img.vietqr.io/image/tcb-19035678901234-compact2.png?amount=${finalPrice.toInt()}&addInfo=$invoiceCode&accountName=CONG%20TY%20TNHH%20EVENTICK";

      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderColor)),
            child: Column(
              children: [
                const Text("Đơn vị chấp nhận thanh toán", style: TextStyle(color: textSecondary, fontSize: 13)),
                const SizedBox(height: 4),
                const Text("CONG TY TNHH EVENTICK", style: TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                      boxShadow: [BoxShadow(color: primaryAmethyst.withValues(alpha: 0.08), blurRadius: 12, spreadRadius: 1)],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        qrUrl,
                        height: 200,
                        width: 200,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const SizedBox(height: 200, width: 200, child: Center(child: CircularProgressIndicator(color: primaryAmethyst)));
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    SnackbarUtil.show("Thành công", "Đã lưu ảnh mã QR thanh toán vào album của bạn.", backgroundColor: Colors.green, colorText: Colors.white);
                  },
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text("Tải mã thanh toán", style: TextStyle(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryAmethyst.withValues(alpha: 0.1),
                    foregroundColor: primaryAmethyst,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderColor)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Thông tin chuyển khoản thủ công", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: textPrimary)),
                const Divider(height: 16, color: borderColor),
                _buildBankDetailRow("Ngân hàng:", "Techcombank (TCB)"),
                _buildBankDetailRow("Số tài khoản:", "1903 5678 9012 34"),
                _buildBankDetailRow("Chủ tài khoản:", "CONG TY TNHH EVENTICK"),
                _buildBankDetailRow("Nội dung chuyển:", invoiceCode),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFCD34D))),
            child: Column(
              children: [
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Color(0xFFD97706), size: 18),
                    SizedBox(width: 8),
                    Expanded(child: Text("Hệ thống tự động kiểm tra giao dịch và chuyển trang khi hoàn tất. Vui lòng giữ ứng dụng mở.", style: TextStyle(fontSize: 12, color: Color(0xFF92400E), height: 1.4))),
                  ],
                ),
                const Divider(height: 16, color: Color(0xFFFCD34D)),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: OutlinedButton.icon(
                    onPressed: controller.isProcessing.value ? null : controller.simulateSuccessfulPayment,
                    icon: const Icon(Icons.flash_on, size: 16),
                    label: const Text("Giả lập Thanh toán thành công (Bấm Test)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD97706),
                      side: const BorderSide(color: Color(0xFFD97706), width: 1.2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      );
    });
  }
}
