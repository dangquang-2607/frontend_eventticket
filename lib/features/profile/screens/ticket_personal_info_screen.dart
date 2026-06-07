import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'edit_ticket_personal_info_screen.dart';

class TicketPersonalInfoScreen extends StatefulWidget {
  final Map<String, dynamic> ticket;

  const TicketPersonalInfoScreen({super.key, required this.ticket});

  @override
  State<TicketPersonalInfoScreen> createState() =>
      _TicketPersonalInfoScreenState();
}

class _TicketPersonalInfoScreenState extends State<TicketPersonalInfoScreen> {
  late Map<String, dynamic> ticket;
  bool _hasChanged = false;

  @override
  void initState() {
    super.initState();
    ticket = Map<String, dynamic>.from(widget.ticket);
  }

  @override
  Widget build(BuildContext context) {
    const Color textPrimary = Color(0xFF0F172A);
    const Color primaryAmethyst = Color(0xFF7C3AED);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Get.back(result: _hasChanged);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: textPrimary),
            onPressed: () => Get.back(result: _hasChanged),
          ),
        title: const Text(
          "Thông tin chi tiết",
          style: TextStyle(
            color: textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
        titleSpacing: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Thông tin cá nhân",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 24),

            _buildInfoField("Tên", ticket['firstName']?.toString() ?? "Trống"),
            _buildInfoField(
              "Họ và tên đệm",
              ticket['lastName']?.toString() ?? "Trống",
            ),
            _buildInfoField(
              "Số điện thoại",
              ticket['phoneNumber']?.toString() ?? "Trống",
            ),
            _buildInfoField(
              "Địa chỉ email",
              ticket['contactEmail']?.toString() ?? "Trống",
            ),
            _buildInfoField(
              "CCCD hoặc hộ chiếu",
              ticket['identityCard']?.toString() ?? "Trống",
            ),
            _buildInfoField(
              "Quốc tịch",
              ticket['nationality']?.toString() ?? "Trống",
            ),
            _buildInfoField(
              "Quốc gia",
              ticket['country']?.toString() ?? "Trống",
            ),
            _buildInfoField(
              "Tỉnh/thành đang sinh sống",
              ticket['city']?.toString() ?? "Trống",
            ),
            _buildInfoField(
              "Giới tính",
              ticket['gender']?.toString() ?? "Trống",
            ),
            _buildInfoField(
              "Ngày sinh",
              _formatDate(ticket['birthDate']?.toString() ?? ""),
            ),

            const SizedBox(height: 80), // Padding for bottom bar
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Colors.grey.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final result = await Get.to(
                    () => EditTicketPersonalInfoScreen(ticket: ticket),
                  );
                  if (result != null && result is Map) {
                    setState(() {
                      ticket.addAll(Map<String, dynamic>.from(result));
                      _hasChanged = true;
                    });
                  }
                },
                icon: const Icon(
                  Icons.more_vert,
                  size: 18,
                  color: primaryAmethyst,
                ),
                label: const Text(
                  "Thay đổi",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryAmethyst,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryAmethyst,
                  side: const BorderSide(color: primaryAmethyst, width: 1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty || dateStr == "Trống") return "Trống";
    try {
      final dt = DateTime.parse(dateStr).toLocal();
      return "${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}";
    } catch (e) {
      return dateStr;
    }
  }

  Widget _buildInfoField(String label, String value) {
    const Color textPrimary = Color(0xFF0F172A);
    const Color textSecondary = Color(0xFF64748B);

    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            value.isEmpty ? " " : value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: textPrimary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
