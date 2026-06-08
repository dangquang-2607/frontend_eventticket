import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/event_controller.dart';

class EventCreateScreen extends GetView<EventController> {
  const EventCreateScreen({super.key});

  Future<void> pickDateTime(BuildContext context, bool isStart) async {
    final today = DateTime.now();
    final currentStart = controller.startTime.value;
    final currentEnd = controller.endTime.value;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (currentStart ?? today)
          : (currentEnd ?? today.add(const Duration(hours: 1))),
      firstDate: today,
      lastDate: DateTime(2100),
    );
    if (pickedDate == null) return;
    if (!context.mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: isStart
          ? (currentStart != null
                ? TimeOfDay.fromDateTime(currentStart)
                : TimeOfDay.now())
          : (currentEnd != null
                ? TimeOfDay.fromDateTime(currentEnd)
                : TimeOfDay.now()),
    );
    if (pickedTime == null) return;

    final dateTime = DateTime.utc(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (isStart) {
      controller.setStartTime(dateTime);
    } else {
      controller.setEndTime(dateTime);
    }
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
          onPressed: () => Get.back(),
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
            key: controller.formKey,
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
                      Obx(() => GestureDetector(
                        onTap: controller.isUploadingImage.value ? null : controller.pickImage,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          height: 180,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: controller.pickedImageFile.value != null
                                  ? primaryAmethyst.withValues(alpha: 0.6)
                                  : borderSlate,
                              width: controller.pickedImageFile.value != null ? 2 : 1.5,
                              style: BorderStyle.solid,
                            ),
                            color: controller.pickedImageFile.value != null
                                ? Colors.transparent
                                : const Color(0xFFF8FAFC),
                          ),
                          child: controller.pickedImageFile.value != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(13),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.file(
                                        controller.pickedImageFile.value!,
                                        fit: BoxFit.cover,
                                      ),
                                      Positioned.fill(
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.transparent,
                                                Colors.black.withValues(alpha: 0.35),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Row(
                                          children: [
                                            _ImageActionButton(
                                              icon: Icons.edit_rounded,
                                              label: "Đổi ảnh",
                                              onTap: controller.pickImage,
                                            ),
                                            const SizedBox(width: 8),
                                            _ImageActionButton(
                                              icon: Icons.close_rounded,
                                              label: "Xóa",
                                              onTap: controller.removeImage,
                                              isDestructive: true,
                                            ),
                                          ],
                                        ),
                                      ),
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
                                        color: primaryAmethyst.withValues(alpha: 0.08),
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
                      )),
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

                      TextFormField(
                        controller: controller.titleCtrl,
                        decoration: inputStyle("Tiêu đề sự kiện *", Icons.title_rounded),
                        style: const TextStyle(color: textPrimary, fontSize: 15),
                        validator: (v) => v == null || v.isEmpty ? "Vui lòng nhập tiêu đề" : null,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: controller.descCtrl,
                        decoration: inputStyle("Mô tả sự kiện *", Icons.description_rounded),
                        maxLines: 4,
                        style: const TextStyle(color: textPrimary, fontSize: 15),
                        validator: (v) => v == null || v.trim().isEmpty ? "Vui lòng nhập mô tả" : null,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: controller.locationCtrl,
                        decoration: inputStyle("Địa điểm *", Icons.location_on_rounded),
                        style: const TextStyle(color: textPrimary, fontSize: 15),
                        validator: (v) => v == null || v.trim().isEmpty ? "Vui lòng nhập địa điểm" : null,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: controller.maxTicketsCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: inputStyle("Số lượng vé tối đa *", Icons.confirmation_number_rounded),
                        style: const TextStyle(color: textPrimary, fontSize: 15),
                        validator: (v) {
                          if (v == null || v.isEmpty) return "Vui lòng nhập số lượng vé";
                          if (int.tryParse(v) == null) return "Vui lòng nhập số nguyên dương";
                          if (int.parse(v) <= 0) return "Số vé phải lớn hơn 0";
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: controller.priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+(\.\d{0,2})?$'))],
                        decoration: inputStyle("Giá vé (đ) *", Icons.local_offer_rounded),
                        style: const TextStyle(color: textPrimary, fontSize: 15),
                        validator: (v) {
                          if (v == null || v.isEmpty) return "Vui lòng nhập giá vé";
                          if (double.tryParse(v) == null) return "Vui lòng nhập giá hợp lệ";
                          if (double.parse(v) < 0) return "Giá vé không được âm";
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

                      Obx(() {
                        bool isLocked = controller.startTime.value != null && 
                                        DateTime.now().isAfter(controller.startTime.value!.subtract(const Duration(days: 1)));
                        return SwitchListTile.adaptive(
                          title: const Text(
                            "Mở đăng ký",
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: textPrimary),
                          ),
                          subtitle: Text(
                            isLocked ? "Đã hết thời gian đăng ký (còn dưới 1 ngày)" : "Cho phép người dùng đặt vé tham dự sự kiện này",
                            style: TextStyle(fontSize: 12, color: isLocked ? Colors.red : textSecondary),
                          ),
                          value: isLocked ? false : controller.isRegistrationOpen.value,
                          onChanged: isLocked ? null : (val) => controller.isRegistrationOpen.value = val,
                          activeThumbColor: Colors.white,
                          activeTrackColor: primaryAmethyst,
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: borderSlate,
                          contentPadding: EdgeInsets.zero,
                        );
                      }),
                      const Divider(color: borderSlate, height: 24),

                      Obx(() => DropdownButtonFormField<String>(
                        initialValue: controller.eventStatus.value,
                        decoration: inputStyle("Trạng thái", Icons.info_outline_rounded),
                        style: const TextStyle(color: textPrimary, fontSize: 15),
                        items: controller.statuses
                            .map((status) => DropdownMenuItem(
                                  value: status,
                                  child: Text(status, style: const TextStyle(color: textPrimary)),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) controller.eventStatus.value = val;
                        },
                      )),
                      const Divider(color: borderSlate, height: 24),

                      GestureDetector(
                        onTap: () => pickDateTime(context, true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                                  const Text('Ngày bắt đầu', style: TextStyle(fontSize: 11, color: textSecondary)),
                                  const SizedBox(height: 4),
                                  Obx(() => Text(
                                    controller.startTime.value == null
                                        ? "Chọn ngày bắt đầu"
                                        : formatter.format(controller.startTime.value!),
                                    style: TextStyle(
                                      color: controller.startTime.value == null ? textSecondary : textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  )),
                                ],
                              ),
                              const Icon(Icons.calendar_month_rounded, color: primaryAmethyst),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      GestureDetector(
                        onTap: () => pickDateTime(context, false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                                  const Text('Ngày kết thúc', style: TextStyle(fontSize: 11, color: textSecondary)),
                                  const SizedBox(height: 4),
                                  Obx(() => Text(
                                    controller.endTime.value == null
                                        ? "Chọn ngày kết thúc"
                                        : formatter.format(controller.endTime.value!),
                                    style: TextStyle(
                                      color: controller.endTime.value == null ? textSecondary : textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  )),
                                ],
                              ),
                              const Icon(Icons.calendar_month_rounded, color: primaryAmethyst),
                            ],
                          ),
                        ),
                      ),

                      Obx(() {
                        if (controller.startTime.value != null && controller.endTime.value != null) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: primaryAmethyst.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: primaryAmethyst.withValues(alpha: 0.15)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.timer_outlined, color: primaryAmethyst, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Thời lượng sự kiện: ${controller.endTime.value!.difference(controller.startTime.value!).inHours}h ${controller.endTime.value!.difference(controller.startTime.value!).inMinutes % 60}m',
                                      style: const TextStyle(color: primaryAmethyst, fontSize: 13, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                Obx(() => Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: controller.isLoading.value
                          ? [borderSlate, borderSlate]
                          : [primaryAmethyst, secondaryViolet],
                    ),
                    boxShadow: [
                      if (!controller.isLoading.value)
                        BoxShadow(
                          color: primaryAmethyst.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: controller.isLoading.value ? null : controller.createEvent,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: controller.isLoading.value
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                          )
                        : Text(
                            controller.isUploadingImage.value ? "Đang upload ảnh..." : "Tạo sự kiện",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                )),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
