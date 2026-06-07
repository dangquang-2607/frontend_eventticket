import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:event_ticket_app/features/events/controllers/payment_controller.dart';

class Step3PaymentSelector extends StatelessWidget {
  final PaymentController controller;

  const Step3PaymentSelector({super.key, required this.controller});

  static const Color primaryAmethyst = Color(0xFF7C3AED);
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color cardColor = Colors.white;

  Widget _buildPaymentMethodTile({required String id, required String title, required String subtitle, required IconData icon, required Color iconBgColor, required Color iconColor}) {
    return Obx(() {
      final isSelected = controller.paymentMethod.value == id;
      return Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? primaryAmethyst : borderColor, width: isSelected ? 2 : 1),
        ),
        child: ListTile(
          onTap: () => controller.paymentMethod.value = id,
          leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: iconBgColor, borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: iconColor)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 14)),
          subtitle: Text(subtitle, style: const TextStyle(color: textSecondary, fontSize: 12)),
          trailing: isSelected ? const Icon(Icons.check_circle, color: primaryAmethyst) : const Icon(Icons.circle_outlined, color: textSecondary),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final originalTotal = controller.calculateOriginalTotal();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderColor)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Tóm tắt đặt vé", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textPrimary)),
                const Divider(height: 16, color: borderColor),
                ...controller.eventTicketTypes.where((t) => (controller.selectedTicketQuantities[t.id] ?? 0) > 0).map((t) {
                  final qty = controller.selectedTicketQuantities[t.id] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      children: [
                        Expanded(child: Text("${t.name} (x$qty)", style: const TextStyle(color: textSecondary, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: 12),
                        Text(t.price > 0 ? "${NumberFormat('#,##0', 'vi_VN').format(t.price * qty)} đ" : "Miễn phí", style: const TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13)),
                      ],
                    ),
                  );
                }),
                const Divider(height: 16, color: borderColor),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Tạm tính:", style: TextStyle(color: textSecondary, fontSize: 13)),
                    Text("${NumberFormat('#,##0', 'vi_VN').format(originalTotal)} đ", style: const TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 13)),
                  ],
                ),
                if (controller.couponDiscount.value > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Mã giảm giá:", style: TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.bold)),
                      Text("- ${NumberFormat('#,##0', 'vi_VN').format(controller.couponDiscount.value)} đ", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent, fontSize: 13)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text("Mã giảm giá (Coupon)", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textPrimary)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderColor)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller.couponController,
                        style: const TextStyle(color: textPrimary, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: "Nhập mã giảm giá (Vd: STICKET10)",
                          hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10.0), borderSide: const BorderSide(color: borderColor)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10.0), borderSide: const BorderSide(color: primaryAmethyst, width: 1.2)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 42,
                      child: ElevatedButton(
                        onPressed: controller.isValidatingCoupon.value ? null : controller.applyCoupon,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryAmethyst,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                          minimumSize: const Size(80, 42),
                        ),
                        child: controller.isValidatingCoupon.value
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text("Áp dụng", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                    ),
                  ],
                ),
                if (controller.couponError.value != null) ...[
                  const SizedBox(height: 6),
                  Text(controller.couponError.value!, style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.w500)),
                ],
                if (controller.couponSuccessMessage.value != null) ...[
                  const SizedBox(height: 6),
                  Text(controller.couponSuccessMessage.value!, style: const TextStyle(color: accentTeal, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (controller.calculateFinalTotal() > 0) ...[
            const Text("Phương thức thanh toán", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textPrimary)),
            const SizedBox(height: 10),
            _buildPaymentMethodTile(
              id: "vietqr",
              title: "VIETQR - Mã QR chuyển khoản",
              subtitle: "Thanh toán nhanh bằng ứng dụng ngân hàng",
              icon: Icons.qr_code_scanner,
              iconBgColor: const Color(0xFFEEF2FF),
              iconColor: primaryAmethyst,
            ),
            const SizedBox(height: 16),
          ],
          CheckboxListTile(
            value: controller.agreeToTerms.value,
            activeColor: primaryAmethyst,
            onChanged: (val) {
              if (val != null) controller.agreeToTerms.value = val;
            },
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text("Tôi đã kiểm tra kỹ số lượng vé, thông tin cá nhân và đồng ý với điều khoản dịch vụ của hệ thống.", style: TextStyle(fontSize: 12, color: textSecondary, height: 1.4)),
          ),
          const SizedBox(height: 20),
        ],
      );
    });
  }
}
