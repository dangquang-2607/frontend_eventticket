class Event {
  final int? id;
  final String title;
  final String description;
  final String location;
  final DateTime startTime;
  final DateTime endTime;
  final int maxTickets;
  final double price;
  final bool isRegistrationOpen;
  final String status;
  final int registeredTickets;
  final String? imageUrl;

  Event({
    this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.startTime,
    required this.endTime,
    required this.maxTickets,
    required this.price,
    this.isRegistrationOpen = true,
    this.status = "Sắp diễn ra",
    this.registeredTickets = 0,
    this.imageUrl,
  });

  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: json['id'],
      title: json['title'],
      description: json['description'] ?? '',
      location: json['location'] ?? '',
      startTime: DateTime.parse(json['startTime']).toUtc(),
      endTime: DateTime.parse(json['endTime']).toUtc(),
      // Handle both field names from API: maxTickets or maxAttendees
      maxTickets: json['maxTickets'] ?? json['maxAttendees'] ?? 0,
      // Handle both field names from API: price or ticketPrice
      price: ((json['price'] ?? json['ticketPrice']) ?? 0.0).toDouble(),
      isRegistrationOpen: json['isRegistrationOpen'] ?? false,
      status: json['status'] ?? 'Sắp diễn ra',
      // Handle both field names from API: registeredTickets or registeredCount
      registeredTickets:
          json['registeredTickets'] ?? json['registeredCount'] ?? 0,
      imageUrl: json['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) "id": id,
      "title": title,
      "description": description,
      "location": location,
      "startTime": startTime.toUtc().toIso8601String(),
      "endTime": endTime.toUtc().toIso8601String(),
      // Use API field names
      "maxAttendees": maxTickets,
      "ticketPrice": price,
      "isRegistrationOpen": isRegistrationOpen,
      "status": status,
      "registeredCount": registeredTickets,
      if (imageUrl != null) "imageUrl": imageUrl,
    };
  }

  // ──────────────────────────────────────────────────────
  // Auto-computed getters — không cần admin cập nhật thủ công
  // ──────────────────────────────────────────────────────

  /// Trạng thái sự kiện tự động từ thời gian thực
  String get computedStatus {
    final now = DateTime.now();
    if (now.isBefore(startTime)) return 'Sắp diễn ra';
    if (now.isAfter(endTime)) return 'Đã kết thúc';
    return 'Đang diễn ra';
  }

  /// [Ưu tiên 1] Sự kiện đã kết thúc → khóa vĩnh viễn
  /// [Ưu tiên 2] Số đã đăng ký >= số vé tối đa → khóa vĩnh viễn
  /// Admin không được mở lại khi bị lock vĩnh viễn.
  bool get isRegistrationPermanentlyLocked {
    final now = DateTime.now();
    // P1: Sự kiện đã kết thúc hoặc còn dưới 1 ngày trước khi bắt đầu
    if (now.isAfter(startTime.subtract(const Duration(days: 1))) || now.isAfter(endTime)) return true;
    // P2: Hết vé (maxTickets > 0 để tránh lỗi khi sự kiện miễn phí không giới hạn)
    if (maxTickets > 0 && registeredTickets >= maxTickets) return true;
    return false;
  }

  /// Thời điểm hệ thống tự động đóng đăng ký trước sự kiện 2 tháng.
  DateTime get registrationAutoCloseAt => DateTime(
    startTime.year,
    startTime.month - 2,
    startTime.day,
    startTime.hour,
    startTime.minute,
  );

  /// Thời điểm khóa vĩnh viễn đăng ký khi sự kiện kết thúc.
  DateTime get registrationPermanentCloseAt => endTime;

  /// [Ưu tiên 3] Đang trong cửa sổ tự động đóng (2 tháng trước start)
  /// nhưng chưa bị lock vĩnh viễn — admin vẫn có thể mở lại.
  bool get isInAutoCloseWindow {
    if (isRegistrationPermanentlyLocked) return false;
    return DateTime.now().isAfter(registrationAutoCloseAt);
  }

  /// Trạng thái đăng ký hiệu lực — áp dụng toàn bộ ưu tiên:
  ///   P1 (< 1 ngày trước start)  → false vĩnh viễn
  ///   P2 (đủ vé)                 → false vĩnh viễn
  ///   P3 + P4                    → tôn trọng [isRegistrationOpen] từ server
  ///                                (backend tự đặt false khi tới 2 tháng,
  ///                                 admin có thể mở lại trước mốc P1/P2)
  bool get computedIsRegistrationOpen {
    if (isRegistrationPermanentlyLocked) return false;
    return isRegistrationOpen;
  }

  /// Nhãn trạng thái đăng ký — dùng chung cho bộ lọc và badge card.
  ///
  /// - "Đang mở bán"              : isRegistrationOpen = true, chưa bị khóa P1/P2.
  /// - "Sắp mở bán"               : isRegistrationOpen = false, chưa bị khóa P1/P2
  ///                                (admin đóng thủ công hoặc auto-close 2 tháng).
  /// - "Đã hết thời gian đăng ký" : bị khóa vĩnh viễn (P1/P2) hoặc sự kiện đã kết thúc.
  String get registrationFilterStatus {
    // Nhóm 3: Đã đóng vĩnh viễn — không thể mở lại.
    if (computedStatus == 'Đã kết thúc' || isRegistrationPermanentlyLocked) {
      return 'Đã hết thời gian đăng ký';
    }

    // Nhóm 2: Đang mở đăng ký (isRegistrationOpen = true, chưa bị P1/P2).
    if (computedIsRegistrationOpen) {
      return 'Đang mở bán';
    }

    // Nhóm 1: Đóng đăng ký nhưng chưa bị khóa vĩnh viễn
    // → admin có thể mở lại bất cứ lúc nào.
    return 'Sắp mở bán';
  }
}
