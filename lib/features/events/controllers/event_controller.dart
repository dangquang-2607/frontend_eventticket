import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:event_ticket_app/features/events/models/event_model.dart';
import 'package:event_ticket_app/features/events/services/event_service.dart';
import 'package:event_ticket_app/core/network/api_client.dart';

class EventController extends GetxController {
  // Form keys
  final formKey = GlobalKey<FormState>();

  // Controllers for EventCreateScreen
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final locationCtrl = TextEditingController();
  final maxTicketsCtrl = TextEditingController();
  final priceCtrl = TextEditingController();

  // Reactive state variables
  final isLoading = false.obs;
  final isRegistrationOpen = true.obs;
  final eventStatus = "Sắp diễn ra".obs;
  final registeredTickets = 0.obs;

  final startTime = Rx<DateTime?>(null);
  final endTime = Rx<DateTime?>(null);

  // Image picker state
  final pickedImageFile = Rx<File?>(null);
  final isUploadingImage = false.obs;
  final _imagePicker = ImagePicker();

  final List<String> statuses = ["Sắp diễn ra", "Đang diễn ra", "Đã kết thúc"];

  @override
  void onClose() {
    titleCtrl.dispose();
    descCtrl.dispose();
    locationCtrl.dispose();
    maxTicketsCtrl.dispose();
    priceCtrl.dispose();
    super.onClose();
  }

  // --- Image Handling ---
  Future<void> pickImage() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (picked != null) {
        pickedImageFile.value = File(picked.path);
      }
    } catch (e) {
      Get.snackbar("Lỗi chọn ảnh", e.toString(), snackPosition: SnackPosition.BOTTOM);
    }
  }

  void removeImage() {
    pickedImageFile.value = null;
  }

  // --- Date Time Handling ---
  void setStartTime(DateTime time) {
    startTime.value = time;
    if (endTime.value != null && endTime.value!.isBefore(time)) {
      endTime.value = time.add(const Duration(hours: 1));
    }
  }

  void setEndTime(DateTime time) {
    endTime.value = time;
  }

  // --- Create Event Action ---
  Future<void> createEvent() async {
    if (!formKey.currentState!.validate() || startTime.value == null || endTime.value == null) {
      Get.snackbar(
        "Lỗi",
        "Vui lòng nhập đầy đủ thông tin",
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (startTime.value!.isAfter(endTime.value!)) {
      Get.snackbar(
        "Lỗi",
        "Ngày bắt đầu phải trước ngày kết thúc",
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (startTime.value!.isAtSameMomentAs(endTime.value!)) {
      Get.snackbar(
        "Lỗi",
        "Ngày bắt đầu và kết thúc không được giống nhau",
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    isLoading.value = true;

    String? uploadedImageUrl;
    if (pickedImageFile.value != null) {
      isUploadingImage.value = true;
      uploadedImageUrl = await EventService.uploadEventImage(pickedImageFile.value!);
      isUploadingImage.value = false;
      if (uploadedImageUrl == null) {
        Get.snackbar(
          "Cảnh báo",
          "Upload ảnh thất bại. Tạo sự kiện không có ảnh.",
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    }

    // Kiểm tra P1: Còn dưới 1 ngày trước khi sự kiện bắt đầu -> buộc đóng đăng ký
    bool finalIsOpen = isRegistrationOpen.value;
    if (DateTime.now().isAfter(startTime.value!.subtract(const Duration(days: 1)))) {
      finalIsOpen = false;
    }

    final newEvent = Event(
      title: titleCtrl.text,
      description: descCtrl.text,
      location: locationCtrl.text,
      startTime: startTime.value!,
      endTime: endTime.value!,
      maxTickets: int.tryParse(maxTicketsCtrl.text) ?? 0,
      price: double.tryParse(priceCtrl.text) ?? 0.0,
      isRegistrationOpen: finalIsOpen,
      status: eventStatus.value,
      registeredTickets: registeredTickets.value,
      imageUrl: uploadedImageUrl,
    );

    try {
      final created = await EventService.createEvent(newEvent);
      isLoading.value = false;

      if (created != null) {
        Get.back(result: true);
        Future.delayed(const Duration(milliseconds: 300), () {
          Get.snackbar(
            "Thành công", 
            "Tạo sự kiện thành công", 
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        });
      } else {
        Get.snackbar(
          "Thất bại", 
          "Tạo sự kiện thất bại", 
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } on ApiException catch (e) {
      isLoading.value = false;
      Get.snackbar("Lỗi", e.message, snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      isLoading.value = false;
      Get.snackbar("Lỗi", "Có lỗi xảy ra: $e", snackPosition: SnackPosition.BOTTOM);
    }
  }
}
