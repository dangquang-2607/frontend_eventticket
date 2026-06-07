import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:event_ticket_app/features/events/controllers/payment_controller.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';

class PaymentFooter extends StatelessWidget {
  final PaymentController controller;

  const PaymentFooter({super.key, required this.controller});

  static const Color primaryAmethyst = Color(0xFF7C3AED);
  static const Color textSecondary = Color(0xFF475569);
  static const Color borderColor = Color(0xFFE2E8F0);

  void _handleFooterAction() {
    final step = controller.currentStep.value;

    if (step == 0) {
      if (controller.calculateTotalTicketsCount() <= 0) {
        SnackbarUtil.show("Chưa chọn vé", "Vui lòng chọn ít nhất 1 vé để tiếp tục.", backgroundColor: Colors.orangeAccent, colorText: Colors.white);
        return;
      }
      controller.currentStep.value = 1;
    } else if (step == 1) {
      FocusManager.instance.primaryFocus?.unfocus();
      
      final text = controller.birthDateController.text.trim();
      if (text.isNotEmpty && controller.birthDate == null) {
        final formats = [DateFormat("dd-MM-yyyy"), DateFormat("dd/MM/yyyy"), DateFormat("yyyy-MM-dd"), DateFormat("MM/dd/yyyy"), DateFormat("yyyy/MM/dd")];
        for (var format in formats) {
          try {
            final parsedDate = format.parse(text);
            controller.birthDate = parsedDate;
            controller.birthDateController.text = DateFormat("dd-MM-yyyy").format(parsedDate);
            break;
          } catch (_) {}
        }
      }

      Future.delayed(const Duration(milliseconds: 100), () {
        if (controller.formKey.currentState?.validate() ?? false) {
          controller.currentStep.value = 2;
        } else {
          SnackbarUtil.show("Thông tin chưa hợp lệ", "Vui lòng kiểm tra lại các trường thông tin có đánh dấu đỏ.", backgroundColor: Colors.redAccent, colorText: Colors.white);
        }
      });
    } else if (step == 2) {
      if (!controller.agreeToTerms.value) {
        SnackbarUtil.show("Chưa xác nhận", "Vui lòng đồng ý với các cam kết để tiếp tục.", backgroundColor: Colors.orangeAccent, colorText: Colors.white);
        return;
      }
      FocusManager.instance.primaryFocus?.unfocus();
      controller.confirmPayment();
    } else if (step == 3) {
      Get.back(); // close if they click close
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final step = controller.currentStep.value;
      final priceToDisplay = step == 3 ? controller.checkoutTotalFinal : controller.calculateFinalTotal();
      final formattedPrice = "${NumberFormat('#,##0', 'vi_VN').format(priceToDisplay)} đ";

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: borderColor, width: 1))),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Tổng tiền", style: TextStyle(color: textSecondary, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(formattedPrice, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryAmethyst)),
                ],
              ),
              const SizedBox(width: 20),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: controller.isProcessing.value ? null : _handleFooterAction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryAmethyst,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE2E8F0),
                      disabledForegroundColor: const Color(0xFF94A3B8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      elevation: 0,
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    child: controller.isProcessing.value
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(
                            step == 0 ? "Tiếp theo" : step == 1 ? "Tiếp tục" : step == 2 ? "Thanh toán" : "Đóng",
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
