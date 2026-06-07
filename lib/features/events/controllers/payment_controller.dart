import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:event_ticket_app/core/constants/api_constants.dart';
import 'package:event_ticket_app/features/profile/models/ticket_type_model.dart';
import 'package:event_ticket_app/features/profile/services/ticket_service.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';
import 'package:event_ticket_app/features/events/screens/payment_success_screen.dart';

class PaymentController extends GetxController {
  final int eventId;
  final String eventTitle;
  final double price;

  PaymentController({
    required this.eventId,
    required this.eventTitle,
    required this.price,
  });

  // Stepper State
  final currentStep = 0.obs;

  // Ticket Selection State
  final eventTicketTypes = <TicketTypeModel>[].obs;
  final selectedTicketQuantities = <int, int>{}.obs;
  final isLoadingTicketTypes = true.obs;

  // Timer State
  Timer? _timer;
  final secondsRemaining = 1200.obs;

  // Form Fields State (Step 2)
  final formKey = GlobalKey<FormState>();
  final hoController = TextEditingController();
  final tenController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final cccdController = TextEditingController();
  final nationalityController = TextEditingController(text: "Việt Nam");
  final countryController = TextEditingController(text: "Việt Nam");
  final cityController = TextEditingController(text: "Hồ Chí Minh");
  
  final gender = "Nam".obs;
  DateTime? birthDate;
  final birthDateController = TextEditingController();

  final vietnamProvinces = [
    "Hồ Chí Minh", "Hà Nội", "Đà Nẵng", "Hải Phòng", "Cần Thơ",
    "Bình Dương", "Đồng Nai", "Khánh Hòa", "Quảng Ninh", "Thừa Thiên Huế",
    "Bà Rịa - Vũng Tàu", "Lâm Đồng", "Kiên Giang", "Khác",
  ];
  final selectedCity = "Hồ Chí Minh".obs;

  // Coupon State (Step 3)
  final couponController = TextEditingController();
  final couponCode = "".obs;
  final couponDiscount = 0.0.obs;
  final couponSuccessMessage = RxnString();
  final couponError = RxnString();
  final isValidatingCoupon = false.obs;

  // Step 3 Selection State
  final paymentMethod = "vietqr".obs;
  final agreeToTerms = false.obs;
  final isProcessing = false.obs;

  // Checkout results
  int? createdInvoiceId;
  String? createdInvoiceCode;
  double checkoutTotalFinal = 0;

  bool _isNavigatingToSuccess = false;
  bool _isCheckingInvoiceStatus = false;

  @override
  void onInit() {
    super.onInit();
    _fetchTicketTypes();
    
    final box = GetStorage();
    final userName = box.read("userName") ?? "";
    final email = box.read("email") ?? "";
    hoController.text = "";
    tenController.text = userName;
    emailController.text = email;
  }

  @override
  void onClose() {
    _timer?.cancel();
    hoController.dispose();
    tenController.dispose();
    phoneController.dispose();
    emailController.dispose();
    cccdController.dispose();
    nationalityController.dispose();
    countryController.dispose();
    cityController.dispose();
    birthDateController.dispose();
    couponController.dispose();
    super.onClose();
  }

  Future<void> _fetchTicketTypes() async {
    isLoadingTicketTypes.value = true;
    try {
      final types = await TicketService.getTicketTypesByEvent(eventId);
      eventTicketTypes.assignAll(types);
      for (var t in types) {
        selectedTicketQuantities[t.id] = 0;
      }
    } catch (e) {
      SnackbarUtil.show(
        "Lỗi",
        "Không thể tải danh sách vé: $e",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    } finally {
      isLoadingTicketTypes.value = false;
    }
  }

  void updateTicketQuantity(int typeId, int quantity) {
    selectedTicketQuantities[typeId] = quantity;
    couponDiscount.value = 0;
    couponCode.value = "";
    couponController.clear();
    couponSuccessMessage.value = null;
    couponError.value = null;
  }

  void startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (secondsRemaining.value > 0) {
        secondsRemaining.value--;
        if (secondsRemaining.value % 3 == 0) {
          await _checkInvoiceStatus();
        }
      } else {
        _timer?.cancel();
        _showTimeoutDialog();
      }
    });
  }

  Future<void> _checkInvoiceStatus() async {
    if (createdInvoiceId == null) return;
    if (_isCheckingInvoiceStatus || _isNavigatingToSuccess) return;

    _isCheckingInvoiceStatus = true;
    try {
      final token = GetStorage().read("accessToken");
      final url = Uri.parse("${AppConstants.registrationsEndpoint}/invoices/status/$createdInvoiceId");
      final response = await http.get(url, headers: {
        "Authorization": "Bearer $token",
        "Accept": "application/json",
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["paymentStatus"] == "Success") {
          if (_isNavigatingToSuccess) return;
          _isNavigatingToSuccess = true;
          _timer?.cancel();
          Get.off(() => PaymentSuccessScreen(eventTitle: eventTitle));
        }
      }
    } catch (e) {
      debugPrint("Lỗi polling hóa đơn: $e");
    } finally {
      _isCheckingInvoiceStatus = false;
    }
  }

  Future<void> applyCoupon() async {
    final code = couponController.text.trim();
    if (code.isEmpty) return;

    isValidatingCoupon.value = true;
    couponError.value = null;
    couponSuccessMessage.value = null;

    try {
      final token = GetStorage().read("accessToken");
      final url = Uri.parse("${AppConstants.apiBaseUrl}/coupons/validate");
      final originalTotal = calculateOriginalTotal();

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"code": code, "orderAmount": originalTotal}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final isValid = data["isValid"] ?? data["IsValid"] ?? false;
        if (isValid) {
          couponDiscount.value = ((data["discountAmount"] ?? data["DiscountAmount"]) as num).toDouble();
          couponCode.value = code;
          couponSuccessMessage.value = data["message"] ?? data["Message"] ?? "Áp dụng thành công.";
        } else {
          couponDiscount.value = 0;
          couponCode.value = "";
          couponError.value = data["message"] ?? data["Message"] ?? "Mã giảm giá không hợp lệ.";
        }
      } else {
        couponDiscount.value = 0;
        couponCode.value = "";
        couponError.value = "Lỗi kết nối máy chủ validate coupon.";
      }
    } catch (e) {
      couponDiscount.value = 0;
      couponCode.value = "";
      couponError.value = "Lỗi mạng: $e";
    } finally {
      isValidatingCoupon.value = false;
    }
  }

  void _showTimeoutDialog() {
    Get.dialog(
      AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Hết thời gian", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Thời gian đăng ký và thanh toán của bạn đã hết hạn."),
        actions: [
          ElevatedButton(
            onPressed: () => Get.close(2),
            child: const Text("OK"),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

  double calculateOriginalTotal() {
    double total = 0;
    for (var t in eventTicketTypes) {
      final qty = selectedTicketQuantities[t.id] ?? 0;
      total += t.price * qty;
    }
    return total;
  }

  double calculateFinalTotal() {
    final original = calculateOriginalTotal();
    final finalPrice = original - couponDiscount.value;
    return finalPrice > 0 ? finalPrice : 0;
  }

  int calculateTotalTicketsCount() {
    int count = 0;
    selectedTicketQuantities.forEach((_, qty) => count += qty);
    return count;
  }

  Future<void> confirmPayment() async {
    isProcessing.value = true;
    try {
      final token = GetStorage().read("accessToken");
      final url = Uri.parse("${AppConstants.registrationsEndpoint}/checkout");

      final selectedTickets = selectedTicketQuantities.entries
          .where((e) => e.value > 0)
          .map((e) => {"ticketTypeId": e.key, "quantity": e.value})
          .toList();

      final body = {
        "eventId": eventId,
        "couponCode": couponCode.value.isNotEmpty ? couponCode.value : null,
        "tickets": selectedTickets,
        "firstName": tenController.text.trim(),
        "lastName": hoController.text.trim(),
        "phoneNumber": phoneController.text.trim(),
        "contactEmail": emailController.text.trim(),
        "identityCard": cccdController.text.trim(),
        "nationality": nationalityController.text.trim(),
        "country": countryController.text.trim(),
        "city": cityController.text.trim(),
        "gender": gender.value,
        "birthDate": birthDate != null ? "${DateFormat("yyyy-MM-dd").format(birthDate!)}T00:00:00Z" : null,
      };

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final bool success = data["success"] ?? data["Success"] ?? false;

        if (success) {
          createdInvoiceId = data["invoiceId"] ?? data["InvoiceId"];
          createdInvoiceCode = data["invoiceCode"] ?? data["InvoiceCode"];
          checkoutTotalFinal = ((data["finalAmount"] ?? data["FinalAmount"] ?? 0) as num).toDouble();

          if (checkoutTotalFinal == 0) {
            if (_isNavigatingToSuccess) return;
            _isNavigatingToSuccess = true;
            _timer?.cancel();
            Get.off(() => PaymentSuccessScreen(eventTitle: eventTitle));
          } else {
            currentStep.value = 3;
            secondsRemaining.value = 1200;
            startTimer();
          }
        } else {
          SnackbarUtil.show("Lỗi", data["message"] ?? "Thất bại", backgroundColor: Colors.redAccent);
        }
      } else {
        SnackbarUtil.show("Lỗi", "Lỗi ${response.statusCode}", backgroundColor: Colors.redAccent);
      }
    } catch (e) {
      SnackbarUtil.show("Lỗi mạng", "$e", backgroundColor: Colors.redAccent);
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> simulateSuccessfulPayment() async {
    if (createdInvoiceCode == null) return;
    isProcessing.value = true;
    try {
      final url = Uri.parse("${AppConstants.apiBaseUrl}/payments/mock-webhook");
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"invoiceCode": createdInvoiceCode}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["success"] == true || data["alreadyPaid"] == true) {
          if (_isNavigatingToSuccess) return;
          _isNavigatingToSuccess = true;
          _timer?.cancel();
          Get.off(() => PaymentSuccessScreen(eventTitle: eventTitle));
        } else {
          SnackbarUtil.show("Lỗi", "Không thể giả lập thanh toán");
        }
      }
    } catch (e) {
      SnackbarUtil.show("Lỗi", "$e");
    } finally {
      isProcessing.value = false;
    }
  }

  void previousStep() {
    if (currentStep.value > 0 && currentStep.value < 3) {
      currentStep.value--;
    } else if (currentStep.value == 3) {
      _timer?.cancel();
      currentStep.value = 2;
    } else {
      Get.back();
    }
  }
}
