import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:event_ticket_app/features/events/controllers/payment_controller.dart';
import 'package:event_ticket_app/features/events/widgets/payment/payment_stepper.dart';
import 'package:event_ticket_app/features/events/widgets/payment/step1_ticket_selection.dart';
import 'package:event_ticket_app/features/events/widgets/payment/step2_info_form.dart';
import 'package:event_ticket_app/features/events/widgets/payment/step3_payment_selector.dart';
import 'package:event_ticket_app/features/events/widgets/payment/step4_vietqr_code.dart';
import 'package:event_ticket_app/features/events/widgets/payment/payment_footer.dart';

class PaymentScreen extends StatelessWidget {
  final int eventId;
  final String eventTitle;
  final double price;

  const PaymentScreen({
    super.key,
    required this.eventId,
    required this.eventTitle,
    required this.price,
  });

  static const Color textPrimary = Color(0xFF0F172A);

  @override
  Widget build(BuildContext context) {
    // Khởi tạo PaymentController
    final controller = Get.put(PaymentController(
      eventId: eventId,
      eventTitle: eventTitle,
      price: price,
    ));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        controller.previousStep();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: textPrimary, size: 20),
            onPressed: controller.previousStep,
          ),
          title: Obx(() {
            final step = controller.currentStep.value;
            String title = "Đăng ký tham gia";
            if (step == 0) title = "Đăng ký tham gia";
            if (step == 1) title = "Điền thông tin";
            if (step == 2) title = "Thanh toán";
            if (step == 3) title = "Chờ xác nhận";
            return Text(title, style: const TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.bold));
          }),
        ),
        body: Column(
          children: [
            PaymentStepper(controller: controller),
            
            // Timer for step 3
            Obx(() {
              if (controller.currentStep.value == 3) {
                final seconds = controller.secondsRemaining.value;
                final mm = (seconds ~/ 60).toString().padLeft(2, '0');
                final ss = (seconds % 60).toString().padLeft(2, '0');
                return Container(
                  width: double.infinity,
                  color: const Color(0xFFFFF7ED),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.timer_outlined, color: Color(0xFFC2410C), size: 18),
                      const SizedBox(width: 8),
                      Text("Thời gian giữ vé: $mm:$ss", style: const TextStyle(color: Color(0xFFC2410C), fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            }),

            // Nội dung theo Step
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
                child: Obx(() {
                  final step = controller.currentStep.value;
                  switch (step) {
                    case 0:
                      return Step1TicketSelection(controller: controller);
                    case 1:
                      return Step2InfoForm(controller: controller);
                    case 2:
                      return Step3PaymentSelector(controller: controller);
                    case 3:
                      return Step4VietQrCode(controller: controller);
                    default:
                      return const SizedBox();
                  }
                }),
              ),
            ),
          ],
        ),
        bottomNavigationBar: PaymentFooter(controller: controller),
      ),
    );
  }
}
