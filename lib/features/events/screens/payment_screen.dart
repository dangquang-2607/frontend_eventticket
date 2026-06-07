import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../../../core/constants/api_constants.dart';
import '../../home/screens/home_screen.dart';
import '../../home/screens/main_screen.dart';
import '../../../data/services/ticket_service.dart';
import '../../../data/models/ticket_type_model.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';

class PaymentScreen extends StatefulWidget {
  final int eventId;
  final String eventTitle;
  final double price;

  const PaymentScreen({
    super.key,
    required this.eventId,
    required this.eventTitle,
    required this.price,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  // Stepper State
  int _currentStep =
      0; // 0: Chọn vé, 1: Thông tin, 2: Thanh toán & Coupon, 3: VietQR Code

  // Ticket Selection State
  List<TicketTypeModel> _eventTicketTypes = [];
  final Map<int, int> _selectedTicketQuantities = {};
  bool _isLoadingTicketTypes = true;

  // Timer State
  Timer? _timer;
  int _secondsRemaining = 1200; // 20 minutes countdown

  // Form Fields State (Step 2)
  final _formKey = GlobalKey<FormState>();
  final _hoController = TextEditingController();
  final _tenController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _cccdController = TextEditingController();
  final _nationalityController = TextEditingController(text: "Việt Nam");
  final _countryController = TextEditingController(text: "Việt Nam");
  final _cityController = TextEditingController(text: "Hồ Chí Minh");
  String _gender = "Nam";
  DateTime? _birthDate;
  final _birthDateController = TextEditingController();

  final List<String> _vietnamProvinces = [
    "Hồ Chí Minh",
    "Hà Nội",
    "Đà Nẵng",
    "Hải Phòng",
    "Cần Thơ",
    "Bình Dương",
    "Đồng Nai",
    "Khánh Hòa",
    "Quảng Ninh",
    "Thừa Thiên Huế",
    "Bà Rịa - Vũng Tàu",
    "Lâm Đồng",
    "Kiên Giang",
    "Khác",
  ];
  String _selectedCity = "Hồ Chí Minh";

  // Coupon State (Step 3)
  final _couponController = TextEditingController();
  String _couponCode = "";
  double _couponDiscount = 0;
  String? _couponSuccessMessage;
  String? _couponError;
  bool _isValidatingCoupon = false;

  // Step 3 Selection State
  String _paymentMethod = "vietqr"; // default is VietQR
  bool _agreeToTerms = false;
  bool _isProcessing = false;

  // Checkout results
  int? _createdInvoiceId;
  String? _createdInvoiceCode;
  double _checkoutTotalFinal = 0;

  // Prevent double navigation and concurrent status checking
  bool _isNavigatingToSuccess = false;
  bool _isCheckingInvoiceStatus = false;

  // Royal Amethyst Light & Slate Color System
  static const Color bgColor = Color(0xFFF8FAFC);
  static const Color cardColor = Colors.white;
  static const Color primaryAmethyst = Color(0xFF7C3AED);
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color borderColor = Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    _fetchTicketTypes();

    // Autofill user details from storage if available
    final box = GetStorage();
    final userName = box.read("userName") ?? "";
    final email = box.read("email") ?? "";
    _hoController.text = "";
    _tenController.text = userName;
    _emailController.text = email;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hoController.dispose();
    _tenController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _cccdController.dispose();
    _nationalityController.dispose();
    _countryController.dispose();
    _cityController.dispose();
    _birthDateController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _fetchTicketTypes() async {
    if (!mounted) return;
    setState(() => _isLoadingTicketTypes = true);
    try {
      final types = await TicketService.getTicketTypesByEvent(widget.eventId);
      if (!mounted) return;
      setState(() {
        _eventTicketTypes = types;
        for (var t in _eventTicketTypes) {
          _selectedTicketQuantities[t.id] = 0;
        }
        _isLoadingTicketTypes = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingTicketTypes = false);
      SnackbarUtil.show(
        "Lỗi",
        "Không thể tải danh sách vé: $e",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) return;
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });

        // Cứ mỗi 3 giây thực hiện kiểm tra trạng thái hóa đơn
        if (_secondsRemaining % 3 == 0) {
          await _checkInvoiceStatus();
        }
      } else {
        _timer?.cancel();
        _showTimeoutDialog();
      }
    });
  }

  Future<void> _checkInvoiceStatus() async {
    if (_createdInvoiceId == null) return;
    if (_isCheckingInvoiceStatus || _isNavigatingToSuccess) return;

    _isCheckingInvoiceStatus = true;
    try {
      final token = _getToken();
      final url = Uri.parse(
        "${AppConstants.registrationsEndpoint}/invoices/status/$_createdInvoiceId",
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
        final status = data["paymentStatus"];
        if (status == "Success") {
          if (_isNavigatingToSuccess) return;
          _isNavigatingToSuccess = true;
          _timer?.cancel();
          Get.off(() => PaymentSuccessScreen(eventTitle: widget.eventTitle));
        }
      }
    } catch (e) {
      debugPrint("Lỗi polling hóa đơn: $e");
    } finally {
      _isCheckingInvoiceStatus = false;
    }
  }

  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty) return;

    setState(() {
      _isValidatingCoupon = true;
      _couponError = null;
      _couponSuccessMessage = null;
    });

    try {
      final token = _getToken();
      final url = Uri.parse("${AppConstants.apiBaseUrl}/coupons/validate");
      final originalTotal = _calculateOriginalTotal();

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
        setState(() {
          _isValidatingCoupon = false;
          final isValid = data["isValid"] ?? data["IsValid"] ?? false;
          if (isValid) {
            _couponDiscount =
                ((data["discountAmount"] ?? data["DiscountAmount"]) as num)
                    .toDouble();
            _couponCode = code;
            _couponSuccessMessage =
                data["message"] ?? data["Message"] ?? "Áp dụng thành công.";
          } else {
            _couponDiscount = 0;
            _couponCode = "";
            _couponError =
                data["message"] ??
                data["Message"] ??
                "Mã giảm giá không hợp lệ.";
          }
        });
      } else {
        setState(() {
          _isValidatingCoupon = false;
          _couponDiscount = 0;
          _couponCode = "";
          _couponError = "Lỗi kết nối máy chủ validate coupon.";
        });
      }
    } catch (e) {
      setState(() {
        _isValidatingCoupon = false;
        _couponDiscount = 0;
        _couponCode = "";
        _couponError = "Lỗi mạng: $e";
      });
    }
  }

  void _showTimeoutDialog() {
    Get.dialog(
      AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          "Hết thời gian giao dịch",
          style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          "Thời gian đăng ký và thanh toán của bạn đã hết hạn. Vui lòng thực hiện lại giao dịch.",
          style: TextStyle(color: textSecondary),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryAmethyst,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Get.close(2); // Quay lại trang chi tiết sự kiện
            },
            child: const Text("OK"),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return "${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}";
  }

  String? _getToken() {
    final box = GetStorage();
    return box.read("accessToken");
  }

  double _calculateOriginalTotal() {
    double total = 0;
    for (var t in _eventTicketTypes) {
      final qty = _selectedTicketQuantities[t.id] ?? 0;
      total += t.price * qty;
    }
    return total;
  }

  double _calculateFinalTotal() {
    final original = _calculateOriginalTotal();
    final finalPrice = original - _couponDiscount;
    return finalPrice > 0 ? finalPrice : 0;
  }

  int _calculateTotalTicketsCount() {
    int count = 0;
    _selectedTicketQuantities.forEach((_, qty) {
      count += qty;
    });
    return count;
  }

  Future<void> confirmPayment() async {
    setState(() => _isProcessing = true);
    try {
      final token = _getToken();
      final url = Uri.parse("${AppConstants.registrationsEndpoint}/checkout");

      final selectedTickets = _selectedTicketQuantities.entries
          .where((e) => e.value > 0)
          .map((e) => {"ticketTypeId": e.key, "quantity": e.value})
          .toList();

      final body = {
        "eventId": widget.eventId,
        "couponCode": _couponCode.isNotEmpty ? _couponCode : null,
        "tickets": selectedTickets,
        "firstName": _tenController.text.trim(),
        "lastName": _hoController.text.trim(),
        "phoneNumber": _phoneController.text.trim(),
        "contactEmail": _emailController.text.trim(),
        "identityCard": _cccdController.text.trim(),
        "nationality": _nationalityController.text.trim(),
        "country": _countryController.text.trim(),
        "city": _cityController.text.trim(),
        "gender": _gender,
        "birthDate": _birthDate != null
            ? "${DateFormat("yyyy-MM-dd").format(_birthDate!)}T00:00:00Z"
            : null,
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
          _createdInvoiceId = data["invoiceId"] ?? data["InvoiceId"];
          _createdInvoiceCode = data["invoiceCode"] ?? data["InvoiceCode"];
          final finalAmt = data["finalAmount"] ?? data["FinalAmount"] ?? 0;
          _checkoutTotalFinal = (finalAmt as num).toDouble();

          if (_checkoutTotalFinal == 0) {
            // Đơn hàng miễn phí -> Đăng ký thành công luôn, bỏ qua bước VietQR
            if (_isNavigatingToSuccess) return;
            _isNavigatingToSuccess = true;
            _timer?.cancel();
            Get.off(() => PaymentSuccessScreen(eventTitle: widget.eventTitle));
          } else {
            // Chuyển sang bước quét mã QR thanh toán
            setState(() {
              _currentStep = 3;
              _secondsRemaining = 1200;
              _isProcessing = false;
            });
            _startTimer();
          }
        } else {
          SnackbarUtil.show(
            "Lỗi đặt vé",
            data["message"] ?? "Đăng ký thất bại",
            backgroundColor: Colors.redAccent,
            colorText: Colors.white,
          );
          setState(() => _isProcessing = false);
        }
      } else {
        final data = jsonDecode(response.body);
        SnackbarUtil.show(
          "Lỗi thanh toán",
          data["message"] ?? "Đăng ký thất bại: Lỗi ${response.statusCode}",
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
        );
        setState(() => _isProcessing = false);
      }
    } catch (e) {
      SnackbarUtil.show(
        "Lỗi mạng",
        "Không thể kết nối đến máy chủ: $e",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      setState(() => _isProcessing = false);
    }
  }

  // Giả lập thanh toán thành công (Test Helper)
  Future<void> _simulateSuccessfulPayment() async {
    if (_createdInvoiceCode == null) return;

    setState(() => _isProcessing = true);
    try {
      final url = Uri.parse("${AppConstants.apiBaseUrl}/payments/mock-webhook");
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"invoiceCode": _createdInvoiceCode}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["success"] == true || data["alreadyPaid"] == true) {
          if (_isNavigatingToSuccess) return;
          _isNavigatingToSuccess = true;
          _timer?.cancel();
          Get.off(() => PaymentSuccessScreen(eventTitle: widget.eventTitle));
        } else {
          SnackbarUtil.show(
            "Lỗi giả lập",
            data["message"] ?? "Không thể giả lập thanh toán",
            backgroundColor: Colors.redAccent,
            colorText: Colors.white,
          );
        }
      } else {
        SnackbarUtil.show(
          "Lỗi máy chủ",
          "Lỗi mã ${response.statusCode} khi giả lập",
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      SnackbarUtil.show(
        "Lỗi kết nối",
        "Lỗi: $e",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finalPrice = _currentStep >= 3
        ? _checkoutTotalFinal
        : _calculateFinalTotal();
    final formattedPrice = finalPrice > 0
        ? "${NumberFormat('#,##0', 'vi_VN').format(finalPrice)} đ"
        : "Miễn phí";

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: textPrimary),
            onPressed: () {
              if (_currentStep > 0 && _currentStep < 3) {
                setState(() {
                  _currentStep--;
                });
              } else if (_currentStep == 3) {
                // Đang hiển thị QR chuyển khoản -> Cho phép hủy để chọn lại
                _timer?.cancel();
                setState(() {
                  _currentStep = 2;
                });
              } else {
                Get.back();
              }
            },
          ),
          title: Text(
            _currentStep == 0
                ? "Chọn loại vé"
                : _currentStep == 1
                ? "Thông tin người đăng ký"
                : _currentStep == 2
                ? "Xác nhận & Giảm giá"
                : "Thanh toán VietQR",
            style: const TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          centerTitle: true,
        ),
        body: Column(
          children: [
            // Step progress indicator
            _buildStepper(),

            // Countdown timer display
            if (_currentStep == 3) _buildCountdownRow(),

            // Step content
            Expanded(
              child: _isLoadingTicketTypes && _currentStep == 0
                  ? const Center(
                      child: CircularProgressIndicator(color: primaryAmethyst),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: _buildCurrentStepContent(),
                    ),
            ),

            // Bottom Price and Action Footer
            _buildPriceFooter(formattedPrice),
          ],
        ),
      ),
    );
  }

  // Progress Stepper Component
  Widget _buildStepper() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildStepItem(1, "Chọn vé", true, _currentStep == 0),
          _buildStepLine(_currentStep >= 1),
          _buildStepItem(2, "Thông tin", _currentStep >= 1, _currentStep == 1),
          _buildStepLine(_currentStep >= 2),
          _buildStepItem(3, "Thanh toán", _currentStep >= 2, _currentStep >= 2),
        ],
      ),
    );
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
                : (isReached
                      ? primaryAmethyst.withValues(alpha: 0.15)
                      : Colors.white),
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive || isReached
                  ? primaryAmethyst
                  : const Color(0xFFCBD5E1),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Text(
              step.toString(),
              style: TextStyle(
                color: isActive
                    ? Colors.white
                    : (isReached ? primaryAmethyst : const Color(0xFF94A3B8)),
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

  // Countdown timer component
  Widget _buildCountdownRow() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Icon(Icons.timer_outlined, color: Color(0xFFEF4444), size: 20),
              SizedBox(width: 8),
              Text(
                "Thời gian còn lại",
                style: TextStyle(
                  color: Color(0xFF991B1B),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          Text(
            _formatDuration(_secondsRemaining),
            style: const TextStyle(
              color: Color(0xFFEF4444),
              fontWeight: FontWeight.bold,
              fontSize: 16,
              fontFamily: "monospace",
            ),
          ),
        ],
      ),
    );
  }

  // Render content according to current step state
  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep1TicketSelection();
      case 1:
        return _buildStep2InfoForm();
      case 2:
        return _buildStep3PaymentSelector();
      case 3:
        return _buildStep4VietQrCode();
      default:
        return _buildStep1TicketSelection();
    }
  }

  // STEP 1: Chọn số lượng vé VIP/Thường
  Widget _buildStep1TicketSelection() {
    if (_eventTicketTypes.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Column(
          children: [
            Icon(
              Icons.confirmation_number_outlined,
              size: 64,
              color: textSecondary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            const Text(
              "Sự kiện chưa mở bán hoặc đã hết vé.",
              style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tóm tắt sự kiện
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
                widget.eventTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.stars, color: primaryAmethyst, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    "Chọn loại vé bên dưới để tiếp tục",
                    style: TextStyle(
                      fontSize: 12,
                      color: primaryAmethyst,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        const Text(
          "Hạng vé đang mở bán",
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _eventTicketTypes.length,
          itemBuilder: (context, index) {
            final tt = _eventTicketTypes[index];
            final qty = _selectedTicketQuantities[tt.id] ?? 0;
            final isVip =
                tt.name.toLowerCase().contains("vip") ||
                tt.name.toLowerCase().contains("sang");

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: qty > 0 ? primaryAmethyst : borderColor,
                  width: qty > 0 ? 1.5 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Icon đại diện
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isVip
                          ? const Color(0xFFFDF2F8)
                          : const Color(0xFFF5F3FF),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isVip ? Icons.stars : Icons.confirmation_number,
                      color: isVip ? Colors.pinkAccent : primaryAmethyst,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Thông tin loại vé
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tt.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                            fontSize: 15,
                          ),
                        ),
                        if (tt.description.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            tt.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          tt.price > 0
                              ? "${NumberFormat('#,##0', 'vi_VN').format(tt.price)} đ"
                              : "Miễn phí",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isVip ? Colors.pinkAccent : primaryAmethyst,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Còn lại: ${tt.remaining} vé",
                          style: TextStyle(
                            fontSize: 11,
                            color: tt.remaining < 10
                                ? Colors.redAccent
                                : Colors.grey,
                            fontWeight: tt.remaining < 10
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bộ tăng giảm số lượng
                  Row(
                    children: [
                      IconButton(
                        onPressed: qty > 0
                            ? () => setState(() {
                                _selectedTicketQuantities[tt.id] = qty - 1;
                                _couponDiscount = 0;
                                _couponCode = "";
                                _couponController.clear();
                                _couponSuccessMessage = null;
                                _couponError = null;
                              })
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                        color: qty > 0 ? primaryAmethyst : Colors.grey.shade300,
                      ),
                      Text(
                        qty.toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      IconButton(
                        onPressed: qty < tt.remaining
                            ? () => setState(() {
                                _selectedTicketQuantities[tt.id] = qty + 1;
                                _couponDiscount = 0;
                                _couponCode = "";
                                _couponController.clear();
                                _couponSuccessMessage = null;
                                _couponError = null;
                              })
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                        color: qty < tt.remaining
                            ? primaryAmethyst
                            : Colors.grey.shade300,
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // STEP 2: Nhập thông tin người tham dự
  Widget _buildStep2InfoForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Form Title
          const Text(
            "Thông tin người tham dự",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 12),

          // Input Card Wrapper
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                // Họ & Tên
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _hoController,
                        style: const TextStyle(color: textPrimary),
                        decoration: _buildInputDeco("Họ và tên đệm *"),
                        validator: (val) => val == null || val.trim().isEmpty
                            ? "Nhập họ và tên đệm"
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _tenController,
                        style: const TextStyle(color: textPrimary),
                        decoration: _buildInputDeco("Tên *"),
                        validator: (val) => val == null || val.trim().isEmpty
                            ? "Nhập tên"
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Số điện thoại
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: textPrimary),
                  decoration: _buildInputDeco("Số điện thoại *").copyWith(
                    prefixText: "(+84) ",
                    prefixStyle: const TextStyle(
                      color: textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return "Nhập số điện thoại";
                    }
                    if (val.trim().length < 9) {
                      return "Số điện thoại không hợp lệ";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Email
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: textPrimary),
                  decoration: _buildInputDeco("Email *"),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return "Nhập email";
                    if (!RegExp(
                      r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]+",
                    ).hasMatch(val)) {
                      return "Email không hợp lệ";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // CCCD / CMND
                TextFormField(
                  controller: _cccdController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: textPrimary),
                  decoration: _buildInputDeco("Số CMND/CCCD *"),
                  validator: (val) => val == null || val.trim().isEmpty
                      ? "Nhập số CMND/CCCD"
                      : null,
                ),
                const SizedBox(height: 16),

                // Quốc tịch & Quốc gia
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _nationalityController,
                        style: const TextStyle(color: textPrimary),
                        decoration: _buildInputDeco("Quốc tịch *"),
                        validator: (val) => val == null || val.trim().isEmpty
                            ? "Nhập quốc tịch"
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _countryController,
                        style: const TextStyle(color: textPrimary),
                        decoration: _buildInputDeco("Quốc gia *"),
                        validator: (val) => val == null || val.trim().isEmpty
                            ? "Nhập quốc gia"
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Tỉnh/Thành phố sinh sống
                DropdownButtonFormField<String>(
                  initialValue: _selectedCity,
                  style: const TextStyle(color: textPrimary),
                  dropdownColor: Colors.white,
                  decoration: _buildInputDeco("Tỉnh/thành đang sinh sống *"),
                  items: _vietnamProvinces
                      .map(
                        (city) =>
                            DropdownMenuItem(value: city, child: Text(city)),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedCity = val;
                        _cityController.text = val;
                      });
                    }
                  },
                  validator: (val) =>
                      val == null || val.isEmpty ? "Chọn tỉnh/thành" : null,
                ),
                const SizedBox(height: 16),

                // Giới tính
                DropdownButtonFormField<String>(
                  initialValue: _gender,
                  style: const TextStyle(color: textPrimary),
                  dropdownColor: Colors.white,
                  decoration: _buildInputDeco("Giới tính *"),
                  items: const [
                    DropdownMenuItem(value: "Nam", child: Text("Nam")),
                    DropdownMenuItem(value: "Nữ", child: Text("Nữ")),
                    DropdownMenuItem(value: "Khác", child: Text("Khác")),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _gender = val);
                  },
                ),
                const SizedBox(height: 16),

                // Ngày sinh Date Picker
                TextFormField(
                  readOnly: true,
                  style: const TextStyle(color: textPrimary),
                  controller: _birthDateController,
                  decoration: _buildInputDeco("Ngày sinh *").copyWith(
                    suffixIcon: const Icon(
                      Icons.calendar_today,
                      color: primaryAmethyst,
                      size: 20,
                    ),
                  ),
                  onTap: () async {
                    DateTime initialDate = _birthDate ?? DateTime(2000, 1, 1);
                    final text = _birthDateController.text.trim();
                    if (_birthDate == null && text.isNotEmpty) {
                      try {
                        initialDate = DateFormat("dd-MM-yyyy").parse(text);
                      } catch (_) {}
                    }
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: initialDate,
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: primaryAmethyst,
                              onPrimary: Colors.white,
                              onSurface: textPrimary,
                            ),
                          ),
                          child: child ?? const SizedBox(),
                        );
                      },
                    );
                    if (pickedDate != null) {
                      setState(() {
                        _birthDate = pickedDate;
                        _birthDateController.text = DateFormat(
                          "dd-MM-yyyy",
                        ).format(pickedDate);
                      });
                    }
                  },
                  validator: (value) {
                    final text = _birthDateController.text.trim();
                    if (text.isEmpty) {
                      return "Chọn ngày sinh";
                    }
                    if (_birthDate == null) {
                      final formats = [
                        DateFormat("dd-MM-yyyy"),
                        DateFormat("dd/MM/yyyy"),
                        DateFormat("yyyy-MM-dd"),
                        DateFormat("MM/dd/yyyy"),
                        DateFormat("yyyy/MM/dd"),
                      ];
                      bool parsed = false;
                      for (var format in formats) {
                        try {
                          format.parse(text);
                          parsed = true;
                          break;
                        } catch (_) {}
                      }
                      if (!parsed) {
                        return "Ngày sinh không hợp lệ (dd-MM-yyyy)";
                      }
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // STEP 3: Phương thức thanh toán & Mã giảm giá
  Widget _buildStep3PaymentSelector() {
    final originalTotal = _calculateOriginalTotal();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bảng tóm tắt vé đã chọn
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
              const Text(
                "Tóm tắt đặt vé",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: textPrimary,
                ),
              ),
              const Divider(height: 16, color: borderColor),

              // Render các loại vé đã chọn
              ..._eventTicketTypes
                  .where((t) => (_selectedTicketQuantities[t.id] ?? 0) > 0)
                  .map((t) {
                    final qty = _selectedTicketQuantities[t.id] ?? 0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              "${t.name} (x$qty)",
                              style: const TextStyle(
                                color: textSecondary,
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            t.price > 0
                                ? "${NumberFormat('#,##0', 'vi_VN').format(t.price * qty)} đ"
                                : "Miễn phí",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              const Divider(height: 16, color: borderColor),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Tạm tính:",
                    style: TextStyle(color: textSecondary, fontSize: 13),
                  ),
                  Text(
                    "${NumberFormat('#,##0', 'vi_VN').format(originalTotal)} đ",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              if (_couponDiscount > 0) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Mã giảm giá:",
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "- ${NumberFormat('#,##0', 'vi_VN').format(_couponDiscount)} đ",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Hộp nhập mã Coupon
        const Text(
          "Mã giảm giá (Coupon)",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _couponController,
                      style: const TextStyle(color: textPrimary, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: "Nhập mã giảm giá (Vd: STICKET10)",
                        hintStyle: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide: const BorderSide(color: borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide: const BorderSide(
                            color: primaryAmethyst,
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      onPressed: _isValidatingCoupon ? null : _applyCoupon,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryAmethyst,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                        minimumSize: const Size(80, 42),
                      ),
                      child: _isValidatingCoupon
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              "Áp dụng",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
              if (_couponError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _couponError!,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if (_couponSuccessMessage != null) ...[
                const SizedBox(height: 6),
                Text(
                  _couponSuccessMessage!,
                  style: const TextStyle(
                    color: accentTeal,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Lựa chọn phương thức thanh toán (chỉ hiển thị nếu final total > 0)
        if (_calculateFinalTotal() > 0) ...[
          const Text(
            "Phương thức thanh toán",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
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

        // Đồng ý với điều khoản sử dụng
        CheckboxListTile(
          value: _agreeToTerms,
          activeColor: primaryAmethyst,
          onChanged: (val) {
            if (val != null) setState(() => _agreeToTerms = val);
          },
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text(
            "Tôi đã kiểm tra kỹ số lượng vé, thông tin cá nhân và đồng ý với điều khoản dịch vụ của hệ thống.",
            style: TextStyle(fontSize: 12, color: textSecondary, height: 1.4),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // STEP 4: Quét mã VietQR Code tự động
  Widget _buildStep4VietQrCode() {
    final invoiceCode = _createdInvoiceCode ?? "STK";
    final finalPrice = _checkoutTotalFinal;

    // VietQR URL công cộng tự động điền đầy đủ tài khoản, số tiền và nội dung
    final qrUrl =
        "https://img.vietqr.io/image/tcb-19035678901234-compact2.png?amount=${finalPrice.toInt()}&addInfo=$invoiceCode&accountName=CONG%20TY%20TNHH%20EVENTICK";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            children: [
              const Text(
                "Đơn vị chấp nhận thanh toán",
                style: TextStyle(color: textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 4),
              const Text(
                "CONG TY TNHH EVENTICK",
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Mã QR chuyển khoản
              Center(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(
                        color: primaryAmethyst.withValues(alpha: 0.08),
                        blurRadius: 12,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      qrUrl,
                      height: 200,
                      width: 200,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const SizedBox(
                          height: 200,
                          width: 200,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: primaryAmethyst,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Tải ảnh xuống
              ElevatedButton.icon(
                onPressed: () {
                  SnackbarUtil.show(
                    "Thành công",
                    "Đã lưu ảnh mã QR thanh toán vào album của bạn.",
                    backgroundColor: Colors.green,
                    colorText: Colors.white,
                  );
                },
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text(
                  "Tải mã thanh toán",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryAmethyst.withValues(alpha: 0.1),
                  foregroundColor: primaryAmethyst,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Thông tin chuyển khoản
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Thông tin chuyển khoản thủ công",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: textPrimary,
                ),
              ),
              const Divider(height: 16, color: borderColor),
              _buildBankDetailRow("Ngân hàng:", "Techcombank (TCB)"),
              _buildBankDetailRow("Số tài khoản:", "1903 5678 9012 34"),
              _buildBankDetailRow("Chủ tài khoản:", "CONG TY TNHH EVENTICK"),
              _buildBankDetailRow("Nội dung chuyển:", invoiceCode),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Hộp chú ý & Nút giả lập (Test Helper)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFCD34D)),
          ),
          child: Column(
            children: [
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Color(0xFFD97706), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Hệ thống tự động kiểm tra giao dịch và chuyển trang khi hoàn tất. Vui lòng giữ ứng dụng mở.",
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF92400E),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 16, color: Color(0xFFFCD34D)),

              // Nút giả lập thanh toán (Chỉ dành cho nhà phát triển kiểm thử nhanh)
              SizedBox(
                width: double.infinity,
                height: 38,
                child: OutlinedButton.icon(
                  onPressed: _isProcessing ? null : _simulateSuccessfulPayment,
                  icon: const Icon(Icons.flash_on, size: 16),
                  label: const Text(
                    "Giả lập Thanh toán thành công (Bấm Test)",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD97706),
                    side: const BorderSide(
                      color: Color(0xFFD97706),
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // Form input decoration utility
  InputDecoration _buildInputDeco(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: textSecondary, fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: primaryAmethyst, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  Widget _buildPaymentMethodTile({
    required String id,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
  }) {
    final isSelected = _paymentMethod == id;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? primaryAmethyst : borderColor,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: ListTile(
        onTap: () {
          setState(() {
            _paymentMethod = id;
          });
        },
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconBgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: textPrimary,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: textSecondary, fontSize: 12),
        ),
        trailing: isSelected
            ? const Icon(Icons.check_circle, color: primaryAmethyst)
            : const Icon(Icons.circle_outlined, color: textSecondary),
      ),
    );
  }

  Widget _buildBankDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: textSecondary, fontSize: 13),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: textPrimary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // Sticky bottom footer displaying price and step navigation buttons
  Widget _buildPriceFooter(String formattedPrice) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Tổng tiền",
                  style: TextStyle(color: textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  formattedPrice,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryAmethyst,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 20),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _handleFooterAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryAmethyst,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFE2E8F0),
                    disabledForegroundColor: const Color(0xFF94A3B8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _currentStep == 0
                              ? "Tiếp theo"
                              : _currentStep == 1
                              ? "Tiếp tục"
                              : _currentStep == 2
                              ? "Thanh toán"
                              : "Đóng",
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Footer button click handler depending on active step
  void _handleFooterAction() {
    if (_currentStep == 0) {
      if (_calculateTotalTicketsCount() <= 0) {
        SnackbarUtil.show(
          "Chưa chọn vé",
          "Vui lòng chọn ít nhất 1 vé để tiếp tục.",
          backgroundColor: Colors.orangeAccent,
          colorText: Colors.white,
        );
        return;
      }
      setState(() {
        _currentStep = 1;
      });
    } else if (_currentStep == 1) {
      FocusManager.instance.primaryFocus
          ?.unfocus(); // Clear focus immediately using FocusManager to close keyboard/autofill safely

      // Parse and format Date of Birth in the event handler (safe from build/validation loops)
      final text = _birthDateController.text.trim();
      if (text.isNotEmpty && _birthDate == null) {
        final formats = [
          DateFormat("dd-MM-yyyy"),
          DateFormat("dd/MM/yyyy"),
          DateFormat("yyyy-MM-dd"),
          DateFormat("MM/dd/yyyy"),
          DateFormat("yyyy/MM/dd"),
        ];
        for (var format in formats) {
          try {
            final parsedDate = format.parse(text);
            setState(() {
              _birthDate = parsedDate;
              _birthDateController.text = DateFormat(
                "dd-MM-yyyy",
              ).format(parsedDate);
            });
            break;
          } catch (_) {}
        }
      }

      // Delay validation slightly to let keyboard closing transition complete safely
      Future.delayed(const Duration(milliseconds: 100), () {
        if (!mounted) return;
        final isValid = _formKey.currentState!.validate();
        debugPrint("Step 2 validation result: $isValid");
        if (isValid) {
          setState(() {
            _currentStep = 2;
          });
        } else {
          SnackbarUtil.show(
            "Thông tin chưa hợp lệ",
            "Vui lòng kiểm tra lại các trường thông tin có đánh dấu đỏ.",
            backgroundColor: Colors.redAccent,
            colorText: Colors.white,
          );
        }
      });
    } else if (_currentStep == 2) {
      if (!_agreeToTerms) {
        SnackbarUtil.show(
          "Chưa xác nhận",
          "Vui lòng đồng ý với các cam kết để tiếp tục.",
          backgroundColor: Colors.orangeAccent,
          colorText: Colors.white,
        );
        return;
      }
      FocusManager.instance.primaryFocus
          ?.unfocus(); // Unfocus coupon text field if open using FocusManager
      confirmPayment();
    } else if (_currentStep == 3) {
      _timer?.cancel();
      Get.offAll(() => const HomeScreen());
    }
  }
}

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
