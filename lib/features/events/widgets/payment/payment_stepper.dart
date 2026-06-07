import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:event_ticket_app/features/events/controllers/payment_controller.dart';

class PaymentStepper extends StatelessWidget {
  final PaymentController controller;

  const PaymentStepper({super.key, required this.controller});

  static const Color primaryAmethyst = Color(0xFF7C3AED);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color borderColor = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final currentStep = controller.currentStep.value;
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: borderColor, width: 1)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildStepItem(1, "Chọn vé", true, currentStep == 0),
            _buildStepLine(currentStep >= 1),
            _buildStepItem(2, "Thông tin", currentStep >= 1, currentStep == 1),
            _buildStepLine(currentStep >= 2),
            _buildStepItem(3, "Thanh toán", currentStep >= 2, currentStep >= 2),
          ],
        ),
      );
    });
  }

  Widget _buildStepItem(int step, String title, bool isReached, bool isActive) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isActive
                ? primaryAmethyst
                : (isReached ? primaryAmethyst.withValues(alpha: 0.15) : Colors.white),
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive || isReached ? primaryAmethyst : const Color(0xFFCBD5E1),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Text(
              step.toString(),
              style: TextStyle(
                color: isActive ? Colors.white : (isReached ? primaryAmethyst : const Color(0xFF94A3B8)),
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            color: isActive ? textPrimary : textSecondary,
            fontSize: 12,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildStepLine(bool isActive) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        height: 1.5,
        color: isActive ? primaryAmethyst : const Color(0xFFE2E8F0),
      ),
    );
  }
}
