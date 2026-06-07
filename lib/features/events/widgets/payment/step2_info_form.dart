import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:event_ticket_app/features/events/controllers/payment_controller.dart';

class Step2InfoForm extends StatelessWidget {
  final PaymentController controller;

  const Step2InfoForm({super.key, required this.controller});

  static const Color primaryAmethyst = Color(0xFF7C3AED);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color borderColor = Color(0xFFE2E8F0);
  static const Color cardColor = Colors.white;

  InputDecoration _buildInputDeco(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: textSecondary, fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: borderColor)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: primaryAmethyst, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Thông tin người tham dự", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textPrimary)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: borderColor)),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: controller.hoController,
                        style: const TextStyle(color: textPrimary),
                        decoration: _buildInputDeco("Họ và tên đệm *"),
                        validator: (val) => val == null || val.trim().isEmpty ? "Nhập họ và tên đệm" : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: controller.tenController,
                        style: const TextStyle(color: textPrimary),
                        decoration: _buildInputDeco("Tên *"),
                        validator: (val) => val == null || val.trim().isEmpty ? "Nhập tên" : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: controller.phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: textPrimary),
                  decoration: _buildInputDeco("Số điện thoại *").copyWith(prefixText: "(+84) ", prefixStyle: const TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return "Nhập số điện thoại";
                    if (val.trim().length < 9) return "Số điện thoại không hợp lệ";
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: controller.emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: textPrimary),
                  decoration: _buildInputDeco("Email *"),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return "Nhập email";
                    if (!RegExp(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]+").hasMatch(val)) return "Email không hợp lệ";
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: controller.cccdController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: textPrimary),
                  decoration: _buildInputDeco("Số CMND/CCCD *"),
                  validator: (val) => val == null || val.trim().isEmpty ? "Nhập số CMND/CCCD" : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: controller.nationalityController,
                        style: const TextStyle(color: textPrimary),
                        decoration: _buildInputDeco("Quốc tịch *"),
                        validator: (val) => val == null || val.trim().isEmpty ? "Nhập quốc tịch" : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: controller.countryController,
                        style: const TextStyle(color: textPrimary),
                        decoration: _buildInputDeco("Quốc gia *"),
                        validator: (val) => val == null || val.trim().isEmpty ? "Nhập quốc gia" : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Obx(() => DropdownButtonFormField<String>(
                  initialValue: controller.selectedCity.value,
                  style: const TextStyle(color: textPrimary),
                  dropdownColor: Colors.white,
                  decoration: _buildInputDeco("Tỉnh/thành đang sinh sống *"),
                  items: controller.vietnamProvinces.map((city) => DropdownMenuItem(value: city, child: Text(city))).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      controller.selectedCity.value = val;
                      controller.cityController.text = val;
                    }
                  },
                  validator: (val) => val == null || val.isEmpty ? "Chọn tỉnh/thành" : null,
                )),
                const SizedBox(height: 16),
                Obx(() => DropdownButtonFormField<String>(
                  initialValue: controller.gender.value,
                  style: const TextStyle(color: textPrimary),
                  dropdownColor: Colors.white,
                  decoration: _buildInputDeco("Giới tính *"),
                  items: const [
                    DropdownMenuItem(value: "Nam", child: Text("Nam")),
                    DropdownMenuItem(value: "Nữ", child: Text("Nữ")),
                    DropdownMenuItem(value: "Khác", child: Text("Khác")),
                  ],
                  onChanged: (val) {
                    if (val != null) controller.gender.value = val;
                  },
                )),
                const SizedBox(height: 16),
                TextFormField(
                  readOnly: true,
                  style: const TextStyle(color: textPrimary),
                  controller: controller.birthDateController,
                  decoration: _buildInputDeco("Ngày sinh *").copyWith(suffixIcon: const Icon(Icons.calendar_today, color: primaryAmethyst, size: 20)),
                  onTap: () async {
                    DateTime initialDate = controller.birthDate ?? DateTime(2000, 1, 1);
                    final text = controller.birthDateController.text.trim();
                    if (controller.birthDate == null && text.isNotEmpty) {
                      try {
                        initialDate = DateFormat("dd-MM-yyyy").parse(text);
                      } catch (_) {}
                    }
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: initialDate,
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                      builder: (context, child) => Theme(
                        data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: primaryAmethyst, onPrimary: Colors.white, onSurface: textPrimary)),
                        child: child ?? const SizedBox(),
                      ),
                    );
                    if (pickedDate != null) {
                      controller.birthDate = pickedDate;
                      controller.birthDateController.text = DateFormat("dd-MM-yyyy").format(pickedDate);
                    }
                  },
                  validator: (value) {
                    final text = controller.birthDateController.text.trim();
                    if (text.isEmpty) return "Chọn ngày sinh";
                    if (controller.birthDate == null) return "Ngày sinh không hợp lệ (dd-MM-yyyy)";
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
}
