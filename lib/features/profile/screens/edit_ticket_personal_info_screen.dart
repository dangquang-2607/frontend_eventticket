import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:event_ticket_app/features/profile/services/profile_service.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';

class EditTicketPersonalInfoScreen extends StatefulWidget {
  final Map<String, dynamic> ticket;

  const EditTicketPersonalInfoScreen({super.key, required this.ticket});

  @override
  State<EditTicketPersonalInfoScreen> createState() =>
      _EditTicketPersonalInfoScreenState();
}

class _EditTicketPersonalInfoScreenState
    extends State<EditTicketPersonalInfoScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _idCardController;
  late TextEditingController _nationalityController;
  late TextEditingController _countryController;
  late TextEditingController _cityController;
  late TextEditingController _genderController;
  late TextEditingController _dobController;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final t = widget.ticket;
    _firstNameController = TextEditingController(text: t['firstName'] ?? '');
    _lastNameController = TextEditingController(text: t['lastName'] ?? '');
    _emailController = TextEditingController(text: t['contactEmail'] ?? '');
    _phoneController = TextEditingController(text: t['phoneNumber'] ?? '');
    _idCardController = TextEditingController(text: t['identityCard'] ?? '');
    _nationalityController = TextEditingController(
      text: t['nationality'] ?? '',
    );
    _countryController = TextEditingController(text: t['country'] ?? '');
    _cityController = TextEditingController(text: t['city'] ?? '');
    _genderController = TextEditingController(text: t['gender'] ?? '');

    // Format date string to yyyy-MM-dd if possible
    String dob = t['birthDate']?.toString() ?? '';
    if (dob.isNotEmpty) {
      try {
        final dt = DateTime.parse(dob).toLocal();
        dob = "${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}";
      } catch (_) {
        if (dob.length > 10) dob = dob.substring(0, 10);
      }
    }
    _dobController = TextEditingController(text: dob);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _idCardController.dispose();
    _nationalityController.dispose();
    _countryController.dispose();
    _cityController.dispose();
    _genderController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    DateTime? initialDate = DateTime.now();
    try {
      if (_dobController.text.isNotEmpty) {
        final parts = _dobController.text.split('-');
        if (parts.length == 3) {
          initialDate = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
        }
      }
    } catch (_) {}

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (pickedDate != null) {
      setState(() {
        _dobController.text =
            "${pickedDate.day.toString().padLeft(2, '0')}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.year}";
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final dobText = _dobController.text.trim();
      String dobPayload = "";
      if (dobText.isNotEmpty) {
        final parts = dobText.split('-');
        if (parts.length == 3) {
          dobPayload = "${parts[2]}-${parts[1]}-${parts[0]}T00:00:00Z";
        } else {
          dobPayload = "${dobText}T00:00:00Z";
        }
      }

      final data = {
        "phoneNumber": _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
        "identityCard": _idCardController.text.trim().isEmpty ? null : _idCardController.text.trim(),
        "nationality": _nationalityController.text.trim().isEmpty ? null : _nationalityController.text.trim(),
        "country": _countryController.text.trim().isEmpty ? null : _countryController.text.trim(),
        "city": _cityController.text.trim().isEmpty ? null : _cityController.text.trim(),
        "gender": _genderController.text.trim().isEmpty ? null : _genderController.text.trim(),
        "birthDate": dobPayload.isEmpty ? null : dobPayload,
      };

      int registrationId = 0;
      if (widget.ticket['registrationId'] != null) {
        registrationId = int.tryParse(widget.ticket['registrationId'].toString()) ?? 0;
      } else if (widget.ticket['id'] != null) {
        registrationId = int.tryParse(widget.ticket['id'].toString()) ?? 0;
      }

      if (registrationId == 0) {
        SnackbarUtil.show("Lỗi", "Không tìm thấy ID đăng ký.");
        return;
      }

      await ProfileService.updateRegistrationInfo(registrationId, data);

      if (mounted) {
        Get.back(result: data); // Return updated data and close screen
        SnackbarUtil.show("Thành công", "Cập nhật thông tin thành công!");
      }
    } catch (e) {
      if (mounted) {
        // Show dialog so user cannot miss the error!
        Get.defaultDialog(
          title: "Lỗi chi tiết",
          middleText: e.toString(),
          textConfirm: "Đóng",
          confirmTextColor: Colors.white,
          onConfirm: () => Get.back(),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    bool enabled = true,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        readOnly: readOnly,
        onTap: onTap,
        decoration: InputDecoration(
          labelText: label,
          filled: !enabled,
          fillColor: !enabled ? Colors.grey[200] : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color textPrimary = Color(0xFF0F172A);
    const Color primaryAmethyst = Color(0xFF7C3AED);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: textPrimary),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Thay đổi thông tin đăng ký",
          style: TextStyle(
            color: textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: false,
        titleSpacing: 0,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: primaryAmethyst),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 16.0,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField(
                      "Tên",
                      _firstNameController,
                      enabled: false,
                    ),
                    _buildTextField("Họ và tên đệm", _lastNameController, enabled: false),
                    _buildTextField(
                      "Địa chỉ email",
                      _emailController,
                      enabled: false,
                    ),
                    _buildTextField("Số điện thoại", _phoneController),
                    _buildTextField("CCCD hoặc hộ chiếu", _idCardController),
                    _buildTextField("Quốc tịch", _nationalityController),
                    _buildTextField("Quốc gia", _countryController),
                    _buildTextField(
                      "Tỉnh/thành phố đang sinh sống",
                      _cityController,
                    ),
                    _buildTextField("Giới tính", _genderController),
                    _buildTextField(
                      "Ngày sinh (YYYY-MM-DD)",
                      _dobController,
                      readOnly: true,
                      onTap: _selectDate,
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryAmethyst,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          "Lưu thay đổi",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }
}
