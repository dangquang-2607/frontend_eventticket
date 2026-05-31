import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:get_storage/get_storage.dart';
import 'package:get/get.dart';
import '../../../core/constants/api_constants.dart';
import '../screens/payment_screen.dart';

class EventUserButtons extends StatefulWidget {
  final int eventId;
  final String eventTitle;
  final double price;

  /// Trạng thái đăng ký hiệu lực (tất cả ưu tiên P1–P4 đã được áp dụng)
  final bool isRegistrationOpen;

  /// [P2] true nếu đã đủ vé (registeredCount >= maxAttendees)
  final bool isAtCapacity;

  /// true nếu sự kiện đã kết thúc (now > endTime)
  final bool isEventEnded;

  const EventUserButtons({
    super.key,
    required this.eventId,
    required this.eventTitle,
    required this.price,
    this.isRegistrationOpen = true,
    this.isAtCapacity = false,
    this.isEventEnded = false,
  });

  @override
  State<EventUserButtons> createState() => _EventUserButtonsState();
}

class _EventUserButtonsState extends State<EventUserButtons> {
  bool isRegistered = false;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    checkRegistration();
  }

  /// Lấy token từ GetStorage (thống nhất với toàn bộ ứng dụng)
  String? _getToken() {
    final box = GetStorage();
    return box.read("accessToken");
  }

  // Kiểm tra trạng thái đăng ký từ backend
  Future<void> checkRegistration() async {
    setState(() => isLoading = true);
    try {
      final token = _getToken();

      final url = Uri.parse(
        "${AppConstants.registrationsEndpoint}/check/${widget.eventId}",
      );

      final response = await http.get(
        url,
        headers: {
          "Authorization": "Bearer $token",
          "Accept": "application/json",
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          isRegistered = data["isRegistered"] ?? false;
        });
      } else {
        setState(() => isRegistered = false);
      }
    } catch (e) {
      setState(() => isRegistered = false);
    } finally {
      setState(() => isLoading = false);
    }
  }

  // Tham gia sự kiện
  Future<void> registerEvent() async {
    setState(() => isLoading = true);
    try {
      final token = _getToken();
      final url = Uri.parse(
        "${AppConstants.registrationsEndpoint}/register-event",
      );

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"eventId": widget.eventId}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() => isRegistered = true);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Đăng ký sự kiện thành công")),
        );
      } else if (response.statusCode == 400) {
        final data = jsonDecode(response.body);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ ${data["message"] ?? "Đã xảy ra lỗi"}")),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Lỗi: ${response.statusCode}")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("❌ Lỗi: $e")));
    } finally {
      setState(() => isLoading = false);
    }
  }

  // Hủy tham gia sự kiện
  Future<void> cancelRegistration() async {
    setState(() => isLoading = true);
    try {
      final token = _getToken();
      final url = Uri.parse(
        "${AppConstants.registrationsEndpoint}/cancel-registration/${widget.eventId}",
      );

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"eventId": widget.eventId}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() => isRegistered = false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Hủy đăng ký thành công")),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Lỗi: ${response.statusCode}")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("❌ Lỗi: $e")));
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> registerEventAndShowSuccess() async {
    setState(() => isLoading = true);
    try {
      final token = _getToken();
      final url = Uri.parse(
        "${AppConstants.registrationsEndpoint}/register-event",
      );

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"eventId": widget.eventId}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() => isRegistered = true);
        if (!mounted) return;
        Get.to(() => PaymentSuccessScreen(eventTitle: widget.eventTitle))?.then(
          (_) {
            checkRegistration();
          },
        );
      } else {
        final data = jsonDecode(response.body);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ ${data["message"] ?? "Đăng ký thất bại"}")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("❌ Lỗi kết nối: $e")));
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryAmethyst = Color(0xFF7C3AED);
    const accentTeal = Color(0xFF0D9488);
    const crimsonRed = Color(0xFFEF4444);

    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(12.0),
          child: CircularProgressIndicator(color: primaryAmethyst),
        ),
      );
    }

    // Đóng đăng ký: hiển thị banner cụ thể theo lý do và disable nút
    if (!widget.isRegistrationOpen) {
      // Xác định nội dung banner theo lý do đóng
      final String message;
      final IconData bannerIcon;
      final Color bannerBg;
      final Color bannerBorder;
      final Color bannerIconColor;

      if (widget.isEventEnded) {
        // Sự kiện đã kết thúc
        message = 'Sự kiện đã kết thúc';
        bannerIcon = Icons.event_busy_rounded;
        bannerBg = Colors.grey.shade50;
        bannerBorder = Colors.grey.shade300;
        bannerIconColor = Colors.grey.shade600;
      } else if (widget.isAtCapacity) {
        // Đã đủ số lượng vé
        message = 'Sự kiện đã đủ số lượng vé';
        bannerIcon = Icons.group_off_rounded;
        bannerBg = Colors.orange.shade50;
        bannerBorder = Colors.orange.shade200;
        bannerIconColor = Colors.orange.shade700;
      } else {
        // Đóng đăng ký (điều kiện P1, P3 hoặc admin đật thủ công)
        message = 'Sự kiện đã đóng đăng ký';
        bannerIcon = Icons.lock_rounded;
        bannerBg = Colors.red.shade50;
        bannerBorder = Colors.red.shade200;
        bannerIconColor = Colors.red.shade600;
      }

      return Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: bannerBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: bannerBorder),
            ),
            child: Row(
              children: [
                Icon(bannerIcon, color: bannerIconColor, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: null, // disabled
                  icon: const Icon(Icons.how_to_reg_rounded),
                  label: const Text('Tham gia sự kiện'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade300,
                    foregroundColor: Colors.grey.shade600,
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: isRegistered
                ? null
                : () {
                    if (widget.price > 0) {
                      Get.to(
                        () => PaymentScreen(
                          eventId: widget.eventId,
                          eventTitle: widget.eventTitle,
                          price: widget.price,
                        ),
                      )?.then((_) {
                        checkRegistration();
                      });
                    } else {
                      registerEventAndShowSuccess();
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: accentTeal,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFE2E8F0),
              disabledForegroundColor: const Color(0xFF94A3B8),
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
              textStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            child: Text(isRegistered ? "Đã đăng ký" : "Tham gia sự kiện"),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: isRegistered ? cancelRegistration : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: crimsonRed,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFF1F5F9),
              disabledForegroundColor: const Color(0xFFCBD5E1),
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
              textStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            child: const Text("Hủy tham gia"),
          ),
        ),
      ],
    );
  }
}
