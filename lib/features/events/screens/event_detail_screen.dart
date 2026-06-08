import 'dart:convert';
import 'dart:io';
import 'package:event_ticket_app/features/events/widgets/events/event_user_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';
import 'package:event_ticket_app/core/constants/api_constants.dart';
import 'package:event_ticket_app/features/events/services/event_service.dart';
import 'package:event_ticket_app/features/events/models/event_model.dart';
import '../../../core/utils/snackbar_util.dart';

class EventDetailScreen extends StatefulWidget {
  final int eventId;
  final String? userRole;
  const EventDetailScreen({super.key, required this.eventId, this.userRole});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  Map<String, dynamic>? event;
  bool isLoading = true;
  String? role;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    fetchEventDetail();
  }

  Future<void> fetchEventDetail() async {
    if (!mounted) return;
    setState(() => isLoading = true);
    try {
      final box = GetStorage();
      final token = box.read('accessToken') as String?;
      role = (box.read('role') as String?) ?? widget.userRole;

      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() => isLoading = false);
          SnackbarUtil.show(
            'Cảnh báo',
            'Token không tồn tại. Vui lòng đăng nhập lại.',
          );
        }
        return;
      }

      final url = Uri.parse('${AppConstants.eventsEndpoint}/${widget.eventId}');
      debugPrint('=== Fetching event detail from: $url ===');

      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      debugPrint('Response status: ${response.statusCode}');
      debugPrint('Raw response body: ${response.body}');

      if (response.statusCode == 200) {
        try {
          final decoded = jsonDecode(response.body);
          debugPrint('=== FULL DECODED JSON ===');
          debugPrint('$decoded');
          debugPrint('===========================');
          debugPrint('Title: ${decoded['title']}');
          debugPrint('Location: ${decoded['location']}');
          debugPrint('Description: ${decoded['description']}');
          debugPrint('StartTime: ${decoded['startTime']}');
          debugPrint('EndTime: ${decoded['endTime']}');
          debugPrint(
            'Price: ${decoded['ticketPrice'] ?? decoded['price']} (type: ${(decoded['ticketPrice'] ?? decoded['price']).runtimeType})',
          );
          debugPrint(
            'MaxTickets: ${decoded['maxAttendees'] ?? decoded['maxTickets']} (type: ${(decoded['maxAttendees'] ?? decoded['maxTickets']).runtimeType})',
          );
          debugPrint(
            'RegisteredTickets: ${decoded['registeredCount'] ?? decoded['registeredTickets']}',
          );
          debugPrint('IsRegistrationOpen: ${decoded['isRegistrationOpen']}');
          debugPrint('Status: ${decoded['status']}');

          if (!mounted) return;

          setState(() {
            event = decoded is Map<String, dynamic>
                ? decoded
                : Map<String, dynamic>.from(decoded);
            isLoading = false;
          });

          debugPrint('Event state updated. Current event: $event');
        } catch (parseError) {
          debugPrint('JSON parse error: $parseError');
          if (mounted) {
            setState(() => isLoading = false);
            SnackbarUtil.show('Lỗi', 'Lỗi parse dữ liệu: $parseError');
          }
        }
      } else {
        if (mounted) {
          setState(() => isLoading = false);
          SnackbarUtil.show(
            'Lỗi',
            'Lỗi ${response.statusCode}: ${response.body}',
          );
        }
      }
    } catch (e, st) {
      debugPrint('fetchEventDetail error: $e\n$st');
      if (mounted) {
        setState(() => isLoading = false);
        SnackbarUtil.show('Lỗi', 'Lỗi: $e');
      }
    }
  }

  Future<void> updateEvent(
    String title,
    String location,
    String start,
    String end,
    String desc, [
    int maxTickets = 0,
    double price = 0,
    bool isRegistrationOpen = false,
    String status = 'Sắp diễn ra',
    String? imageUrl,
  ]) async {
    try {
      debugPrint('=== updateEvent called ===');
      debugPrint('  title: $title');
      debugPrint('  location: $location');
      debugPrint('  start: $start');
      debugPrint('  end: $end');
      debugPrint('  desc: $desc');
      debugPrint('  maxTickets: $maxTickets');
      debugPrint('  price: $price');
      debugPrint('  isRegistrationOpen: $isRegistrationOpen');
      debugPrint('  status: $status');

      final updatedEvent = Event(
        id: widget.eventId,
        title: title,
        location: location,
        startTime: DateTime.parse(start).toLocal(),
        endTime: DateTime.parse(end).toLocal(),
        description: desc,
        maxTickets: maxTickets,
        price: price,
        isRegistrationOpen: isRegistrationOpen,
        status: status,
        registeredTickets:
            event?['registeredCount'] ?? event?['registeredTickets'] ?? 0,
        imageUrl: imageUrl ?? event?['imageUrl'],
      );

      debugPrint('Event object created: ${updatedEvent.toJson()}');
      debugPrint('Calling EventService.updateEvent');
      final success = await EventService.updateEvent(updatedEvent);

      if (!mounted) return;
      if (success) {
        debugPrint('Update successful, fetching new data');
        SnackbarUtil.show('Thành công', 'Cập nhật thành công');

        // Force rebuild trước fetch để ensure UI refresh
        setState(() {
          _hasChanges = true;
          event = null;
          isLoading = true;
        });

        // Add small delay để ensure backend xử lý xong
        await Future.delayed(const Duration(milliseconds: 800));

        debugPrint('Starting fetchEventDetail after update');
        await fetchEventDetail();
        debugPrint('fetchEventDetail completed');
      } else {
        debugPrint('Update failed: service returned false');
        SnackbarUtil.show('Lỗi', 'Cập nhật thất bại');
      }
    } catch (e, st) {
      debugPrint('updateEvent error: $e\n$st');
      if (mounted) {
        SnackbarUtil.show('Lỗi', 'Lỗi: $e');
      }
    }
  }

  Future<void> deleteEvent() async {
    try {
      final box = GetStorage();
      final token = box.read('accessToken') as String?;
      if (token == null || token.isEmpty) return;

      final response = await http.delete(
        Uri.parse('${AppConstants.eventsEndpoint}/${widget.eventId}'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        if (!mounted) return;
        SnackbarUtil.show('Thành công', 'Sự kiện đã bị xóa');
        Navigator.pop(context, true);
      } else {
        if (!mounted) return;
        SnackbarUtil.show('Lỗi', 'Lỗi khi xóa: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('deleteEvent error: $e');
    }
  }

  void showEditDialog() async {
    final titleCtrl = TextEditingController(text: event?['title'] ?? '');
    final locationCtrl = TextEditingController(text: event?['location'] ?? '');
    final descCtrl = TextEditingController(text: event?['description'] ?? '');
    final maxTicketsCtrl = TextEditingController(
      text: (event?['maxAttendees'] ?? event?['maxTickets'] ?? 0).toString(),
    );
    final priceCtrl = TextEditingController(
      text: (event?['ticketPrice'] ?? event?['price'] ?? 0).toString(),
    );
    final startCtrl = TextEditingController(text: event?['startTime'] ?? '');
    final endCtrl = TextEditingController(text: event?['endTime'] ?? '');
    File? pickedImage;
    bool isUploading = false;

    debugPrint('=== showEditDialog ===');
    debugPrint('Event data: $event');
    debugPrint('maxTicketsCtrl: ${maxTicketsCtrl.text}');
    debugPrint('priceCtrl: ${priceCtrl.text}');
    debugPrint('startTime raw: ${event?['startTime']}');
    debugPrint('endTime raw: ${event?['endTime']}');

    final formatter = DateFormat("dd-MM-yyyy HH:mm");
    // Checkbox thủ công — kết hợp với ưu tiên P1/P2 khi lưu
    bool isRegistrationOpen = event?['isRegistrationOpen'] ?? false;
    DateTime? startTime = event?['startTime'] != null
        ? DateTime.parse(event!['startTime']).toLocal()
        : null;
    DateTime? endTime = event?['endTime'] != null
        ? DateTime.parse(event!['endTime']).toLocal()
        : null;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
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
            if (!context.mounted) return;

            final pickedTime = await showTimePicker(
              context: context,
              initialTime: isStart
                  ? TimeOfDay.fromDateTime(startTime ?? DateTime.now())
                  : TimeOfDay.fromDateTime(endTime ?? DateTime.now()),
            );
            if (pickedTime == null) return;

            final dateTime = DateTime.utc(
              pickedDate.year,
              pickedDate.month,
              pickedDate.day,
              pickedTime.hour,
              pickedTime.minute,
            );

            setState(() {
              if (isStart) {
                startTime = dateTime;
                startCtrl.text = formatter.format(dateTime);
                // Nếu endTime cũ nhỏ hơn startTime mới, auto set endTime
                if (endTime != null && endTime!.isBefore(startTime!)) {
                  endTime = startTime!.add(const Duration(hours: 1));
                  endCtrl.text = formatter.format(endTime!);
                }
              } else {
                endTime = dateTime;
                endCtrl.text = formatter.format(dateTime);
              }
            });
          }

          // ── Tính trạng thái khóa dựa trên startTime hiện tại trong dialog ──
          // Recomputed mỗi khi setState() được gọi (vd: khi đổi ngày)
          final now = DateTime.now();
          final bool lockByTime = startTime != null && now.isAfter(startTime!.subtract(const Duration(days: 1)));
          final bool lockByCapacity =
              _maxAttendees > 0 && _registeredCount >= _maxAttendees;
          final bool permanentlyLocked = lockByTime || lockByCapacity;
          final String lockReason = lockByTime
              ? 'Đã hết thời gian đăng ký (còn dưới 1 ngày)'
              : (lockByCapacity ? 'Sự kiện đã đủ số lượng vé' : '');
          // P3: Đang trong cửa sổ 2-tháng (admin vẫn mở lại được)
          final bool inAutoCloseWindow =
              !permanentlyLocked &&
              startTime != null &&
              now.isAfter(
                DateTime(
                  startTime!.year,
                  startTime!.month - 2,
                  startTime!.day,
                  startTime!.hour,
                  startTime!.minute,
                ),
              );

          return AlertDialog(
            title: const Text('Chỉnh sửa sự kiện'),
            content: SingleChildScrollView(
              child: Column(
                children: [
                  // ── Pick Image ──
                  GestureDetector(
                    onTap: () async {
                      final picker = ImagePicker();
                      final picked = await picker.pickImage(
                        source: ImageSource.gallery,
                      );
                      if (picked != null) {
                        setState(() {
                          pickedImage = File(picked.path);
                        });
                      }
                    },
                    child: Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade400),
                      ),
                      child: pickedImage != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                pickedImage!,
                                fit: BoxFit.cover,
                              ),
                            )
                          : (event?['imageUrl'] != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      '${AppConstants.baseStaticUrl}${event!['imageUrl']}',
                                      fit: BoxFit.cover,
                                      cacheHeight: 450,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.broken_image,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  )
                                : const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo,
                                        size: 40,
                                        color: Colors.grey,
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'Nhấn để chọn ảnh banner',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                    ],
                                  )),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Tên sự kiện'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Mô tả'),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationCtrl,
                    decoration: const InputDecoration(labelText: 'Địa điểm'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: maxTicketsCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Số lượng vé tối đa',
                      hintText: 'Chỉ nhập số',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+(\.\d{0,2})?$'),
                      ),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Giá vé (đ)',
                      hintText: 'Chỉ nhập số',
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => pickDateTime(true),
                    child: TextField(
                      controller: startCtrl,
                      enabled: false,
                      decoration: const InputDecoration(
                        labelText: 'Thời gian bắt đầu',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => pickDateTime(false),
                    child: TextField(
                      controller: endCtrl,
                      enabled: false,
                      decoration: const InputDecoration(
                        labelText: 'Thời gian kết thúc',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                    ),
                  ),
                  if (startTime != null && endTime != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.blue.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info,
                              color: Colors.blue,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Khoảng thời gian: ${endTime!.difference(startTime!).inHours}h ${endTime!.difference(startTime!).inMinutes % 60}m',
                                style: const TextStyle(
                                  color: Colors.blue,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  // ── Checkbox mở đăng ký với logic ưu tiên ──
                  CheckboxListTile(
                    value: permanentlyLocked ? false : isRegistrationOpen,
                    // Disable khi bị khóa vĩnh viễn (P1 hoặc P2)
                    onChanged: permanentlyLocked
                        ? null
                        : (val) =>
                              setState(() => isRegistrationOpen = val ?? false),
                    title: const Text('Mở đăng ký'),
                    subtitle: Text(
                      permanentlyLocked
                          ? lockReason
                          : (isRegistrationOpen
                                ? 'Đang mở đăng ký'
                                : 'Đang đóng đăng ký'),
                      style: TextStyle(
                        color: permanentlyLocked
                            ? Colors.red.shade600
                            : Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: const Color(0xFF1A73E8),
                    checkColor: Colors.white,
                  ),
                  // Cảnh báo đỏ: đóng vĩnh viễn (P1 hoặc P2)
                  if (permanentlyLocked)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_rounded,
                            color: Colors.red.shade600,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              lockReason,
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  // Cảnh báo vàng: cửa sổ 2-tháng, admin vẫn mở lại được (P3)
                  if (inAutoCloseWindow)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.orange.shade700,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Đã qua thời điểm tự động đóng đăng ký (2 tháng trước sự kiện). '
                              'Bạn vẫn có thể bật lại đăng ký.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  // Ghi chú xanh: trạng thái sự kiện tự động tính
                  Row(
                    children: const [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.blue,
                        size: 14,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Trạng thái sự kiện (Sắp/Đang/Đã kết thúc) '
                          'tự động tính theo thời gian — không cần nhập thủ công.',
                          style: TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: isUploading
                    ? null
                    : () async {
                        // Validation
                        if (startTime == null || endTime == null) {
                          SnackbarUtil.show(
                            'Thông báo',
                            'Vui lòng chọn cả ngày bắt đầu và kết thúc',
                          );
                          return;
                        }

                        if (startTime!.isAfter(endTime!)) {
                          SnackbarUtil.show(
                            'Thông báo',
                            'Ngày bắt đầu phải trước ngày kết thúc',
                          );
                          return;
                        }

                        if (startTime!.isAtSameMomentAs(endTime!)) {
                          SnackbarUtil.show(
                            'Thông báo',
                            'Ngày bắt đầu và kết thúc không được giống nhau',
                          );
                          return;
                        }

                        setState(() => isUploading = true);

                        String? newImageUrl;
                        if (pickedImage != null) {
                          newImageUrl = await EventService.uploadEventImage(
                            pickedImage!,
                          );
                        }

                        if (!context.mounted) return;
                        Navigator.pop(context);
                        debugPrint('=== Save button clicked ===');
                        debugPrint('titleCtrl: ${titleCtrl.text.trim()}');
                        debugPrint('locationCtrl: ${locationCtrl.text.trim()}');
                        debugPrint('descCtrl: ${descCtrl.text.trim()}');
                        debugPrint(
                          'maxTicketsCtrl: ${maxTicketsCtrl.text.trim()} => ${int.tryParse(maxTicketsCtrl.text) ?? 0}',
                        );
                        debugPrint(
                          'priceCtrl: ${priceCtrl.text.trim()} => ${double.tryParse(priceCtrl.text) ?? 0}',
                        );
                        debugPrint(
                          'startTime: ${startTime?.toIso8601String()}',
                        );
                        debugPrint('endTime: ${endTime?.toIso8601String()}');
                        // Tự động tính status từ thời gian
                        final now = DateTime.now();
                        final autoStatus = now.isBefore(startTime!)
                            ? 'Sắp diễn ra'
                            : (now.isAfter(endTime!)
                                  ? 'Đã kết thúc'
                                  : 'Đang diễn ra');

                        // Áp dụng ưu tiên P1 & P2 để xác định isRegistrationOpen cuối cùng
                        final maxT = int.tryParse(maxTicketsCtrl.text) ?? 0;
                        // P1: Còn dưới 1 ngày trước khi sự kiện bắt đầu
                        final saveLockedByTime = now.isAfter(startTime!.subtract(const Duration(days: 1)));
                        // P2: Đủ vé
                        final saveLockedByCapacity =
                            maxT > 0 && _registeredCount >= maxT;
                        // Nếu bị lock vĩnh viễn → buộc false; ngược lại dùng checkbox
                        final finalIsOpen =
                            (saveLockedByTime || saveLockedByCapacity)
                            ? false
                            : isRegistrationOpen;

                        updateEvent(
                          titleCtrl.text.trim(),
                          locationCtrl.text.trim(),
                          startTime!.toUtc().toIso8601String(),
                          endTime!.toUtc().toIso8601String(),
                          descCtrl.text.trim(),
                          maxT,
                          double.tryParse(priceCtrl.text) ?? 0,
                          finalIsOpen,
                          autoStatus,
                          newImageUrl,
                        );
                      },
                child: isUploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Lưu'),
              ),
            ],
          );
        },
      ),
    );
  }

  void confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa sự kiện'),
        content: const Text('Bạn có chắc muốn xóa sự kiện này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm == true) await deleteEvent();
  }

  bool get isOrganizer => role?.toLowerCase() == 'organizer';
  bool get isUser => role?.toLowerCase() == 'user';

  // Helper methods
  String _formatDateTime(dynamic dateTime) {
    if (dateTime == null) return 'N/A';
    try {
      final dt = (dateTime is String ? DateTime.parse(dateTime) : dateTime)
          .toLocal();
      final formatter = DateFormat('dd-MM-yyyy HH:mm');
      return formatter.format(dt);
    } catch (e) {
      return 'N/A';
    }
  }

  String _formatPrice(dynamic price) {
    if (price == null) return '0 đ';
    try {
      final priceNum = price is String
          ? double.parse(price)
          : (price as num).toDouble();
      final formatter = NumberFormat('#,##0', 'vi_VN');
      return '${formatter.format(priceNum)} đ';
    } catch (e) {
      return '0 đ';
    }
  }

  /// Tính trạng thái sự kiện tự động từ startTime/endTime
  String _computedStatus() {
    if (event == null) return 'N/A';
    try {
      final start = DateTime.parse(event!['startTime'] as String).toLocal();
      final end = DateTime.parse(event!['endTime'] as String).toLocal();
      final now = DateTime.now();
      if (now.isBefore(start)) return 'Sắp diễn ra';
      if (now.isAfter(end)) return 'Đã kết thúc';
      return 'Đang diễn ra';
    } catch (_) {
      return event!['status'] ?? 'N/A';
    }
  }

  // ──────────── Registration priority helpers ────────────

  /// Tiện ích: lấy số vé đã đăng ký từ event data
  int get _registeredCount =>
      (event?['registeredCount'] ?? event?['registeredTickets'] ?? 0) as int;

  /// Tiện ích: lấy số vé tối đa từ event data
  int get _maxAttendees =>
      (event?['maxAttendees'] ?? event?['maxTickets'] ?? 0) as int;

  /// [P1] Đóng vĩnh viễn nếu < 1 ngày trước sự kiện bắt đầu hoặc đã kết thúc
  bool _isLockedByTime() {
    if (event == null) return false;
    try {
      final start = DateTime.parse(event!['startTime'] as String).toLocal();
      // Khóa vĩnh viễn khi còn dưới 1 ngày trước khi sự kiện bắt đầu
      return DateTime.now().isAfter(start.subtract(const Duration(days: 1)));
    } catch (_) {
      return false;
    }
  }

  /// [P2] Đóng vĩnh viễn nếu đã đủ vé (registeredCount >= maxAttendees)
  bool _isAtCapacity() {
    if (event == null) return false;
    return _maxAttendees > 0 && _registeredCount >= _maxAttendees;
  }

  ({bool locked, String reason}) _registrationLockInfo() {
    if (_isLockedByTime()) {
      return (locked: true, reason: 'Đã hết thời gian đăng ký');
    }
    if (_isAtCapacity()) {
      return (locked: true, reason: 'Sự kiện đã đủ số lượng vé');
    }
    return (locked: false, reason: '');
  }

  /// Trạng thái đăng ký hiệu lực — áp dụng toàn bộ ưu tiên:
  ///   P1 (< 1 ngày trước start) → false vĩnh viễn
  ///   P2 (đủ vé)                → false vĩnh viễn
  ///   Backend canUserRegister   → dùng nếu backend trả về
  ///   P3 + P4                   → theo [isRegistrationOpen] từ server
  bool _computedIsRegistrationOpen() {
    if (event == null) return false;
    // P1 & P2: khóa vĩnh viễn phía client
    if (_registrationLockInfo().locked) return false;
    // Ưu tiên trường canUserRegister từ Backend (nếu có)
    if (event!.containsKey('canUserRegister') &&
        event!['canUserRegister'] != null) {
      return event!['canUserRegister'] as bool;
    }
    // Fallback: dùng isRegistrationOpen từ backend
    return event!['isRegistrationOpen'] ?? false;
  }

  /// Màu badge theo trạng thái
  Color _statusColor(String status) {
    switch (status) {
      case 'Đang diễn ra':
        return Colors.green.shade600;
      case 'Đã kết thúc':
        return Colors.red.shade600;
      default: // Sắp diễn ra
        return Colors.orange.shade700;
    }
  }

  Widget _buildInfoItem({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          const Divider(height: 1, color: Color(0xFFE2E8F0), indent: 60),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryAmethyst = Color(0xFF7C3AED);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _hasChanges);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: const Text(
          'Chi tiết sự kiện',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: fetchEventDetail,
          ),
          if (event != null && isOrganizer)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  showEditDialog();
                } else if (value == 'delete') {
                  confirmDelete();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Xóa', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: primaryAmethyst),
            )
          : event == null
          ? const Center(
              child: Text(
                'Không có dữ liệu',
                style: TextStyle(color: Color(0xFF475569)),
              ),
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header image
                  SizedBox(
                    width: double.infinity,
                    height: 220,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (event!['imageUrl'] != null &&
                            event!['imageUrl'].toString().isNotEmpty)
                          Image.network(
                            '${AppConstants.baseStaticUrl}${event!['imageUrl']}',
                            fit: BoxFit.cover,
                            cacheHeight: 660, // 220 * 3
                            errorBuilder: (_, __, ___) => Image.asset(
                              'assets/images/events/event.png',
                              fit: BoxFit.cover,
                              cacheHeight: 660,
                            ),
                          )
                        else
                          Image.asset(
                            'assets/images/events/event.png',
                            fit: BoxFit.cover,
                            cacheHeight: 660,
                          ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.black.withValues(alpha: 0.4),
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.4),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        // Status badge — tự tính theo thời gian thực
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Builder(
                            builder: (_) {
                              final status = _computedStatus();
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _statusColor(status),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  status,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Content
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title
                        Text(
                          event!['title'] ?? 'Không có tiêu đề',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Info cards
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF0F172A,
                                ).withValues(alpha: 0.03),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              // Location
                              _buildInfoItem(
                                icon: Icons.location_on,
                                iconColor: const Color(0xFFEF4444),
                                label: 'Địa điểm',
                                value: event!['location'] ?? 'Không rõ',
                                isFirst: true,
                              ),
                              // Start time
                              _buildInfoItem(
                                icon: Icons.event_available,
                                iconColor: primaryAmethyst,
                                label: 'Bắt đầu',
                                value: _formatDateTime(event!['startTime']),
                              ),
                              // End time
                              _buildInfoItem(
                                icon: Icons.event_busy,
                                iconColor: const Color(0xFFF59E0B),
                                label: 'Kết thúc',
                                value: _formatDateTime(event!['endTime']),
                              ),
                              // Price
                              _buildInfoItem(
                                icon: Icons.local_offer,
                                iconColor: const Color(0xFF0D9488),
                                label: 'Giá vé',
                                value: _formatPrice(
                                  event!['ticketPrice'] ?? event!['price'] ?? 0,
                                ),
                              ),
                              // Max tickets
                              _buildInfoItem(
                                icon: Icons.confirmation_number,
                                iconColor: const Color(0xFF3B82F6),
                                label: 'Vé tối đa',
                                value:
                                    '${event!['maxAttendees'] ?? event!['maxTickets'] ?? 0} vé',
                              ),
                              // Registered
                              _buildInfoItem(
                                icon: Icons.people,
                                iconColor: const Color(0xFF8B5CF6),
                                label: 'Đã đăng ký',
                                value:
                                    '${event!['registeredCount'] ?? event!['registeredTickets'] ?? 0} người',
                              ),
                              // Trạng thái đăng ký — áp dụng toàn bộ ưu tiên P1-P4
                              Builder(
                                builder: (_) {
                                  final isOpen = _computedIsRegistrationOpen();
                                  final lockInfo = _registrationLockInfo();
                                  // Hiển thị lý do cụ thể khi bị khóa vĩnh viễn
                                  final String regValue =
                                      (!isOpen && lockInfo.locked)
                                      ? lockInfo.reason
                                      : (isOpen
                                            ? 'Mở đăng ký'
                                            : 'Đóng đăng ký');
                                  return _buildInfoItem(
                                    icon: isOpen
                                        ? Icons.lock_open_rounded
                                        : Icons.lock_rounded,
                                    iconColor: isOpen
                                        ? Colors.green.shade600
                                        : Colors.red.shade600,
                                    label: 'Trạng thái đăng ký',
                                    value: regValue,
                                    isLast: true,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Description section
                        const Text(
                          'Mô tả sự kiện',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF0F172A,
                                ).withValues(alpha: 0.03),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            event!['description'] ?? 'Không có mô tả',
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.6,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // User buttons
                        if (isUser)
                          EventUserButtons(
                            eventId: widget.eventId,
                            eventTitle: event!['title'] ?? 'Sự kiện',
                            price:
                                double.tryParse(
                                  (event!['ticketPrice'] ??
                                          event!['price'] ??
                                          0)
                                      .toString(),
                                ) ??
                                0.0,
                            isRegistrationOpen: _computedIsRegistrationOpen(),
                            isAtCapacity: _isAtCapacity(),
                            isEventEnded: _computedStatus() == 'Đã kết thúc',
                            onRegistrationChanged: fetchEventDetail,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ),
    );
  }
}
