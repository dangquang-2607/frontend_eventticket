import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:event_ticket_app/features/events/models/event_model.dart';
import 'package:event_ticket_app/features/events/services/event_service.dart';
import 'package:event_ticket_app/core/network/api_client.dart';

class EventCreateScreen extends StatefulWidget {
  const EventCreateScreen({super.key});

  @override
  State<EventCreateScreen> createState() => _EventCreateScreenState();
}

class _EventCreateScreenState extends State<EventCreateScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController titleCtrl = TextEditingController();
  final TextEditingController descCtrl = TextEditingController();
  final TextEditingController locationCtrl = TextEditingController();
  final TextEditingController maxTicketsCtrl = TextEditingController();
  final TextEditingController priceCtrl = TextEditingController();
  DateTime? startTime;
  DateTime? endTime;

  bool isLoading = false;
  bool isRegistrationOpen = true;
  String eventStatus = "Sắp diễn ra";
  int registeredTickets = 0;

  // ── Image picker state ──────────────────────────────────────
  File? _pickedImageFile;
  bool _isUploadingImage = false;
  final ImagePicker _imagePicker = ImagePicker();

  final List<String> statuses = ["Sắp diễn ra", "Đang diễn ra", "Đã kết thúc"];

  Future<void> _pickImage() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() => _pickedImageFile = File(picked.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Lỗi chọn ảnh: $e")));
      }
    }
  }

  void _removeImage() => setState(() => _pickedImageFile = null);

  Future<void> handleCreate() async {
    if (!_formKey.currentState!.validate() ||
        startTime == null ||
        endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng nhập đầy đủ thông tin")),
      );
      return;
    }

    // Validate ngày bắt đầu < ngày kết thúc
    if (startTime!.isAfter(endTime!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("❌ Ngày bắt đầu phải trước ngày kết thúc"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (startTime!.isAtSameMomentAs(endTime!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("❌ Ngày bắt đầu và kết thúc không được giống nhau"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    // Upload ảnh trước nếu người dùng đã chọn
    String? uploadedImageUrl;
    if (_pickedImageFile != null) {
      setState(() => _isUploadingImage = true);
      uploadedImageUrl = await EventService.uploadEventImage(_pickedImageFile!);
      setState(() => _isUploadingImage = false);
      if (uploadedImageUrl == null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("⚠️ Upload ảnh thất bại. Tạo sự kiện không có ảnh."),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }

    final newEvent = Event(
      title: titleCtrl.text,
      description: descCtrl.text,
      location: locationCtrl.text,
      startTime: startTime!,
      endTime: endTime!,
      maxTickets: int.tryParse(maxTicketsCtrl.text) ?? 0,
      price: double.tryParse(priceCtrl.text) ?? 0.0,
      isRegistrationOpen: isRegistrationOpen,
      status: eventStatus,
      registeredTickets: registeredTickets,
      imageUrl: uploadedImageUrl,
    );

    try {
      final created = await EventService.createEvent(newEvent);

      setState(() => isLoading = false);

      if (created != null) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Tạo sự kiện thành công")));
        Navigator.pop(context, true);
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Tạo sự kiện thất bại")));
      }
    } on ApiException catch (e) {
      setState(() => isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      setState(() => isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
    }
  }

  Future<void> pickDateTime(bool isStart) async {
    final today = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (startTime ?? today)
          : (endTime ?? today.add(const Duration(hours: 1))),
      firstDate: today,
      lastDate: DateTime(2100),
    );
    if (pickedDate == null) return;
    if (!mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: isStart
          ? (startTime != null
                ? TimeOfDay.fromDateTime(startTime!)
                : TimeOfDay.now())
          : (endTime != null
                ? TimeOfDay.fromDateTime(endTime!)
                : TimeOfDay.now()),
    );
    if (pickedTime == null) return;

    final dateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() {
      if (isStart) {
        startTime = dateTime;
        // Nếu endTime cũ nhỏ hơn startTime mới, auto set endTime
        if (endTime != null && endTime!.isBefore(startTime!)) {
          endTime = startTime!.add(const Duration(hours: 1));
        }
      } else {
        endTime = dateTime;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final formatter = DateFormat("dd-MM-yyyy HH:mm");
    const primaryAmethyst = Color(0xFF7C3AED);
    const secondaryViolet = Color(0xFFC084FC);
    const textPrimary = Color(0xFF0F172A);
    const textSecondary = Color(0xFF475569);
    const borderSlate = Color(0xFFE2E8F0);

    InputDecoration inputStyle(String label, IconData icon) {
      return InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: textSecondary, fontSize: 14),
        prefixIcon: Icon(icon, color: textSecondary, size: 20),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderSlate, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryAmethyst, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text("Tạo sự kiện mới"),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: textPrimary,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        titleTextStyle: const TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: borderSlate, height: 1),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Ảnh sự kiện ──────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderSlate),
                    boxShadow: [
                      BoxShadow(
                        color: textPrimary.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.image_rounded,
                            color: primaryAmethyst,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            "Ảnh banner sự kiện",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "(Không bắt buộc)",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Preview / Picker area
                      GestureDetector(
                        onTap: _isUploadingImage ? null : _pickImage,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          height: 180,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _pickedImageFile != null
                                  ? primaryAmethyst.withValues(alpha: 0.6)
                                  : borderSlate,
                              width: _pickedImageFile != null ? 2 : 1.5,
                              style: _pickedImageFile != null
                                  ? BorderStyle.solid
                                  : BorderStyle.solid,
                            ),
                            color: _pickedImageFile != null
                                ? Colors.transparent
                                : const Color(0xFFF8FAFC),
                          ),
                          child: _pickedImageFile != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(13),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.file(
                                        _pickedImageFile!,
                                        fit: BoxFit.cover,
                                      ),
                                      // Gradient overlay
                                      Positioned.fill(
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.transparent,
                                                Colors.black.withValues(
                                                  alpha: 0.35,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Nút xóa + đổi ảnh
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Row(
                                          children: [
                                            _ImageActionButton(
                                              icon: Icons.edit_rounded,
                                              label: "Đổi ảnh",
                                              onTap: _pickImage,
                                            ),
                                            const SizedBox(width: 8),
                                            _ImageActionButton(
                                              icon: Icons.close_rounded,
                                              label: "Xóa",
                                              onTap: _removeImage,
                                              isDestructive: true,
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Label phía dưới
                                      const Positioned(
                                        bottom: 10,
                                        left: 0,
                                        right: 0,
                                        child: Center(
                                          child: Text(
                                            "Nhấn để đổi ảnh",
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: primaryAmethyst.withValues(
                                          alpha: 0.08,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.add_photo_alternate_rounded,
                                        size: 36,
                                        color: primaryAmethyst,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      "Chọn ảnh từ thư viện",
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: primaryAmethyst,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "JPG, PNG, WebP — tối đa 10MB",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Form Container
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderSlate),
                    boxShadow: [
                      BoxShadow(
                        color: textPrimary.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        "Thông tin chi tiết",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Tiêu đề sự kiện
                      TextFormField(
                        controller: titleCtrl,
                        decoration: inputStyle(
                          "Tiêu đề sự kiện *",
                          Icons.title_rounded,
                        ),
                        style: const TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                        ),
                        validator: (v) => v == null || v.isEmpty
                            ? "Vui lòng nhập tiêu đề"
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Mô tả
                      TextFormField(
                        controller: descCtrl,
                        decoration: inputStyle(
                          "Mô tả sự kiện",
                          Icons.description_rounded,
                        ),
                        maxLines: 4,
                        style: const TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Địa điểm
                      TextFormField(
                        controller: locationCtrl,
                        decoration: inputStyle(
                          "Địa điểm",
                          Icons.location_on_rounded,
                        ),
                        style: const TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Số lượng vé tối đa
                      TextFormField(
                        controller: maxTicketsCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: inputStyle(
                          "Số lượng vé tối đa *",
                          Icons.confirmation_number_rounded,
                        ),
                        style: const TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return "Vui lòng nhập số lượng vé";
                          }
                          if (int.tryParse(v) == null) {
                            return "Vui lòng nhập số nguyên dương";
                          }
                          if (int.parse(v) <= 0) {
                            return "Số vé phải lớn hơn 0";
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Giá vé
                      TextFormField(
                        controller: priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d+(\.\d{0,2})?$'),
                          ),
                        ],
                        decoration: inputStyle(
                          "Giá vé (đ) *",
                          Icons.local_offer_rounded,
                        ),
                        style: const TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return "Vui lòng nhập giá vé";
                          }
                          if (double.tryParse(v) == null) {
                            return "Vui lòng nhập giá hợp lệ";
                          }
                          if (double.parse(v) < 0) {
                            return "Giá vé không được âm";
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Settings Container
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderSlate),
                    boxShadow: [
                      BoxShadow(
                        color: textPrimary.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        "Cấu hình & Thời gian",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Mở đăng ký switch
                      SwitchListTile.adaptive(
                        title: const Text(
                          "Mở đăng ký",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: textPrimary,
                          ),
                        ),
                        subtitle: const Text(
                          "Cho phép người dùng đặt vé tham dự sự kiện này",
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                        value: isRegistrationOpen,
                        onChanged: (val) {
                          setState(() => isRegistrationOpen = val);
                        },
                        activeThumbColor: Colors.white,
                        activeTrackColor: primaryAmethyst,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: borderSlate,
                        contentPadding: EdgeInsets.zero,
                      ),
                      const Divider(color: borderSlate, height: 24),

                      // Trạng thái dropdown
                      DropdownButtonFormField<String>(
                        initialValue: eventStatus,
                        decoration: inputStyle(
                          "Trạng thái",
                          Icons.info_outline_rounded,
                        ),
                        style: const TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                        ),
                        items: statuses
                            .map(
                              (status) => DropdownMenuItem(
                                value: status,
                                child: Text(
                                  status,
                                  style: const TextStyle(color: textPrimary),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => eventStatus = val);
                          }
                        },
                      ),
                      const Divider(color: borderSlate, height: 24),

                      // Ngày bắt đầu
                      GestureDetector(
                        onTap: () => pickDateTime(true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderSlate),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Ngày bắt đầu',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    startTime == null
                                        ? "Chọn ngày bắt đầu"
                                        : formatter.format(startTime!),
                                    style: TextStyle(
                                      color: startTime == null
                                          ? textSecondary
                                          : textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const Icon(
                                Icons.calendar_month_rounded,
                                color: primaryAmethyst,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Ngày kết thúc
                      GestureDetector(
                        onTap: () => pickDateTime(false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderSlate),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Ngày kết thúc',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    endTime == null
                                        ? "Chọn ngày kết thúc"
                                        : formatter.format(endTime!),
                                    style: TextStyle(
                                      color: endTime == null
                                          ? textSecondary
                                          : textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const Icon(
                                Icons.calendar_month_rounded,
                                color: primaryAmethyst,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Duration info box
                      if (startTime != null && endTime != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: primaryAmethyst.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: primaryAmethyst.withValues(alpha: 0.15),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.timer_outlined,
                                color: primaryAmethyst,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Thời lượng sự kiện: ${endTime!.difference(startTime!).inHours}h ${endTime!.difference(startTime!).inMinutes % 60}m',
                                  style: const TextStyle(
                                    color: primaryAmethyst,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Button submit
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: isLoading
                          ? [borderSlate, borderSlate]
                          : [primaryAmethyst, secondaryViolet],
                    ),
                    boxShadow: [
                      if (!isLoading)
                        BoxShadow(
                          color: primaryAmethyst.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: isLoading ? null : handleCreate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            _isUploadingImage
                                ? "Đang upload ảnh..."
                                : "Tạo sự kiện",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Nút action trên ảnh preview (Đổi / Xóa) ────────────────────────────────────

class _ImageActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _ImageActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDestructive
        ? Colors.red.withValues(alpha: 0.85)
        : Colors.black.withValues(alpha: 0.55);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 14),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
