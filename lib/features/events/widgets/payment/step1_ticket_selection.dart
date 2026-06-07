import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:event_ticket_app/features/events/controllers/payment_controller.dart';

class Step1TicketSelection extends StatelessWidget {
  final PaymentController controller;

  const Step1TicketSelection({super.key, required this.controller});

  static const Color primaryAmethyst = Color(0xFF7C3AED);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color borderColor = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoadingTicketTypes.value) {
        return const Center(child: CircularProgressIndicator(color: primaryAmethyst));
      }

      if (controller.eventTicketTypes.isEmpty) {
        return Container(
          padding: const EdgeInsets.all(24),
          alignment: Alignment.center,
          child: Column(
            children: [
              Icon(Icons.confirmation_number_outlined, size: 64, color: textSecondary.withValues(alpha: 0.3)),
              const SizedBox(height: 12),
              const Text("Sự kiện chưa mở bán hoặc đã hết vé.", style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary)),
            ],
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.eventTitle,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                const Row(
                  children: [
                    Icon(Icons.stars, color: primaryAmethyst, size: 16),
                    SizedBox(width: 6),
                    Text("Chọn loại vé bên dưới để tiếp tục", style: TextStyle(fontSize: 12, color: primaryAmethyst, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text("Hạng vé đang mở bán", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textPrimary)),
          const SizedBox(height: 12),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: controller.eventTicketTypes.length,
            itemBuilder: (context, index) {
              final tt = controller.eventTicketTypes[index];
              final isVip = tt.name.toLowerCase().contains("vip") || tt.name.toLowerCase().contains("sang");

              return Obx(() {
                final qty = controller.selectedTicketQuantities[tt.id] ?? 0;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: qty > 0 ? primaryAmethyst : borderColor, width: qty > 0 ? 1.5 : 1),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 8, offset: const Offset(0, 2))],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: isVip ? const Color(0xFFFDF2F8) : const Color(0xFFF5F3FF), shape: BoxShape.circle),
                        child: Icon(isVip ? Icons.stars : Icons.confirmation_number, color: isVip ? Colors.pinkAccent : primaryAmethyst, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tt.name, style: const TextStyle(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 15)),
                            if (tt.description.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(tt.description, style: const TextStyle(fontSize: 12, color: textSecondary), maxLines: 2, overflow: TextOverflow.ellipsis),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              tt.price > 0 ? "${NumberFormat('#,##0', 'vi_VN').format(tt.price)} đ" : "Miễn phí",
                              style: TextStyle(fontWeight: FontWeight.bold, color: isVip ? Colors.pinkAccent : primaryAmethyst, fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text("Còn lại: ${tt.remaining} vé", style: TextStyle(fontSize: 11, color: tt.remaining < 10 ? Colors.redAccent : Colors.grey, fontWeight: tt.remaining < 10 ? FontWeight.bold : FontWeight.normal)),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: qty > 0 ? () => controller.updateTicketQuantity(tt.id, qty - 1) : null,
                            icon: const Icon(Icons.remove_circle_outline),
                            color: qty > 0 ? primaryAmethyst : Colors.grey.shade300,
                          ),
                          Text(qty.toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          IconButton(
                            onPressed: qty < tt.remaining ? () => controller.updateTicketQuantity(tt.id, qty + 1) : null,
                            icon: const Icon(Icons.add_circle_outline),
                            color: qty < tt.remaining ? primaryAmethyst : Colors.grey.shade300,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              });
            },
          ),
        ],
      );
    });
  }
}
