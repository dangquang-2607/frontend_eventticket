import 'dart:io';

class AppConstants {
  // API Base URL — tự động chọn host theo platform
  // Android Emulator: 10.0.2.2 trỏ về localhost máy host
  // Windows / iOS / macOS / Web: dùng localhost trực tiếp
  static String get apiBaseUrl {
    if (Platform.isAndroid) {
      return "http://10.0.2.2:5054/api";
    }
    return "http://localhost:5054/api";
  }

  /// Base URL cho static files (wwwroot) — dùng để tạo full URL ảnh upload
  static String get baseStaticUrl {
    if (Platform.isAndroid) {
      return "http://10.0.2.2:5054";
    }
    return "http://localhost:5054";
  }

  // Auth endpoints
  static String get loginEndpoint => "$apiBaseUrl/auth/login";
  static String get registerEndpoint => "$apiBaseUrl/auth/register";

  // Admin endpoints
  static String get adminUsersEndpoint => "$apiBaseUrl/admin/users";

  // Events endpoints
  static String get eventsEndpoint => "$apiBaseUrl/events";

  // Ticket endpoints
  static String get ticketTypesEndpoint => "$apiBaseUrl/ticket-types";
  static String get ticketsEndpoint => "$apiBaseUrl/tickets";

  // Statistics endpoints
  static String get statisticsRevenueEndpoint =>
      "$apiBaseUrl/admin/statistics/revenue";
  static String get statisticsEventsEndpoint =>
      "$apiBaseUrl/admin/statistics/events";

  // Profile endpoints
  static String get profileEndpoint => "$apiBaseUrl/profile";

  // Registrations endpoints
  static String get registrationsEndpoint => "$apiBaseUrl/registrations";
}
