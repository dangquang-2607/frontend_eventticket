import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../core/routes/app_routes.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';

/// API Client trung tâm — xử lý:
/// - Tự động đính kèm Authorization header
/// - Timeout 30 giây cho mọi request
/// - Xử lý 401 (token hết hạn) → tự động redirect về Login
/// - Phân loại lỗi mạng rõ ràng cho user
class ApiClient {
  static const Duration _timeout = Duration(seconds: 30);
  static final GetStorage _box = GetStorage();

  /// Lấy access token từ bộ nhớ cục bộ
  static String? _getToken() => _box.read("accessToken");

  /// Kiểm tra token có hết hạn chưa
  static bool _isTokenExpired() {
    final expiryStr = _box.read("tokenExpiry") as String?;
    if (expiryStr == null) return false;
    try {
      final expiry = DateTime.parse(expiryStr);
      return DateTime.now().isAfter(expiry);
    } catch (_) {
      return false;
    }
  }

  /// Xây dựng headers chung cho mọi request
  static Map<String, String> _buildHeaders({bool withAuth = true}) {
    final headers = <String, String>{
      "Content-Type": "application/json",
      "Accept": "application/json",
    };
    if (withAuth) {
      final token = _getToken();
      if (token != null && token.isNotEmpty) {
        headers["Authorization"] = "Bearer $token";
      }
    }
    return headers;
  }

  /// Xử lý response chung — check 401 và trả về parsed body
  /// [withAuth] = false khi gọi từ login/register → không redirect, parse message thực từ backend
  static dynamic _handleResponse(
    http.Response response, {
    bool withAuth = true,
  }) {
    if (response.statusCode == 401) {
      if (withAuth) {
        _handleUnauthorized();
        throw ApiException(
          "Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.",
          401,
        );
      }
    }

    if (response.statusCode == 403) {
      throw ApiException("Tài khoản của bạn đã bị khóa.", 403);
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return response.body;
      }
    }

    // Parse error message từ server
    String errorMessage = "Lỗi ${response.statusCode}";
    try {
      final errorData = jsonDecode(response.body);
      if (errorData is Map<String, dynamic>) {
        if (errorData.containsKey("message")) {
          errorMessage = errorData["message"].toString();
        } else if (errorData.containsKey("errors")) {
          final errors = errorData["errors"];
          if (errors is Map) {
            final msgs = errors.values
                .expand(
                  (v) =>
                      v is List ? v.map((e) => e.toString()) : [v.toString()],
                )
                .join('; ');
            errorMessage = msgs.isNotEmpty
                ? msgs
                : (errorData["title"]?.toString() ?? errorMessage);
          } else {
            errorMessage = errorData["title"]?.toString() ?? errorMessage;
          }
        } else if (errorData.containsKey("title")) {
          errorMessage = errorData["title"].toString();
        }
      } else if (errorData is String) {
        errorMessage = errorData;
      }
    } catch (_) {
      if (response.body.isNotEmpty) {
        errorMessage = response.body;
      }
    }

    throw ApiException(errorMessage, response.statusCode);
  }

  /// Xử lý lỗi mạng/timeout
  static Never _handleError(Object error) {
    if (error is SocketException) {
      throw ApiException("Mất kết nối mạng. Vui lòng kiểm tra lại.", 0);
    }
    if (error is TimeoutException) {
      throw ApiException("Server không phản hồi. Vui lòng thử lại.", 0);
    }
    if (error is FormatException) {
      throw ApiException("Dữ liệu phản hồi không hợp lệ.", 0);
    }
    if (error is ApiException) {
      throw error;
    }
    throw ApiException("Có lỗi xảy ra: $error", 0);
  }

  /// Xử lý khi nhận 401 — xóa session và redirect về Login
  static void _handleUnauthorized() {
    _box.remove("accessToken");
    _box.remove("role");
    _box.remove("userName");
    _box.remove("tokenExpiry");

    if (Get.currentRoute != AppRoutes.login) {
      Get.offAllNamed(AppRoutes.login);
      SnackbarUtil.show( 
        "Hết phiên đăng nhập",
        "Vui lòng đăng nhập lại để tiếp tục.",
        
      );
    }
  }

  // ─── PUBLIC METHODS ────────────────────────────────────────────

  /// HTTP GET
  static Future<dynamic> get(String endpoint, {bool withAuth = true}) async {
    if (withAuth && _isTokenExpired()) {
      _handleUnauthorized();
      throw ApiException("Token hết hạn.", 401);
    }

    try {
      debugPrint('[API] GET $endpoint');
      final url = Uri.parse(endpoint);
      final response = await http
          .get(url, headers: _buildHeaders(withAuth: withAuth))
          .timeout(_timeout);
      debugPrint('[API] GET ${response.statusCode} $endpoint');
      return _handleResponse(response, withAuth: withAuth);
    } on TimeoutException {
      _handleError(TimeoutException('Timeout'));
    } catch (e) {
      _handleError(e);
    }
  }

  /// HTTP POST
  static Future<dynamic> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool withAuth = true,
  }) async {
    if (withAuth && _isTokenExpired()) {
      _handleUnauthorized();
      throw ApiException("Token hết hạn.", 401);
    }

    try {
      debugPrint('[API] POST $endpoint');
      final url = Uri.parse(endpoint);
      final response = await http
          .post(
            url,
            headers: _buildHeaders(withAuth: withAuth),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(_timeout);
      debugPrint('[API] POST ${response.statusCode} $endpoint');
      return _handleResponse(response, withAuth: withAuth);
    } on TimeoutException {
      _handleError(TimeoutException('Timeout'));
    } catch (e) {
      _handleError(e);
    }
  }

  /// HTTP DELETE
  static Future<dynamic> delete(
    String endpoint, {
    bool withAuth = true,
  }) async {
    if (withAuth && _isTokenExpired()) {
      _handleUnauthorized();
      throw ApiException("Token hết hạn.", 401);
    }

    try {
      debugPrint('[API] DELETE $endpoint');
      final url = Uri.parse(endpoint);
      final response = await http
          .delete(url, headers: _buildHeaders(withAuth: withAuth))
          .timeout(_timeout);
      debugPrint('[API] DELETE ${response.statusCode} $endpoint');
      return _handleResponse(response, withAuth: withAuth);
    } on TimeoutException {
      _handleError(TimeoutException('Timeout'));
    } catch (e) {
      _handleError(e);
    }
  }

  /// HTTP PUT
  static Future<dynamic> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool withAuth = true,
  }) async {
    if (withAuth && _isTokenExpired()) {
      _handleUnauthorized();
      throw ApiException("Token hết hạn.", 401);
    }

    try {
      debugPrint('[API] PUT $endpoint');
      final url = Uri.parse(endpoint);
      final response = await http
          .put(
            url,
            headers: _buildHeaders(withAuth: withAuth),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(_timeout);
      return _handleResponse(response, withAuth: withAuth);
    } catch (e) {
      _handleError(e);
    }
  }

  /// HTTP PATCH
  static Future<dynamic> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool withAuth = true,
  }) async {
    if (withAuth && _isTokenExpired()) {
      _handleUnauthorized();
      throw ApiException("Token hết hạn.", 401);
    }

    try {
      debugPrint('[API] PATCH $endpoint');
      final url = Uri.parse(endpoint);
      final response = await http
          .patch(
            url,
            headers: _buildHeaders(withAuth: withAuth),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(_timeout);
      return _handleResponse(response, withAuth: withAuth);
    } catch (e) {
      _handleError(e);
    }
  }

  /// HTTP Multipart POST — dùng để upload file ảnh
  static Future<dynamic> postMultipart(
    String endpoint,
    File file, {
    String fieldName = 'file',
  }) async {
    if (_isTokenExpired()) {
      _handleUnauthorized();
      throw ApiException("Token hết hạn.", 401);
    }

    try {
      debugPrint('[API] MULTIPART POST $endpoint');
      final url = Uri.parse(endpoint);
      final request = http.MultipartRequest('POST', url);

      // Auth header
      final token = _getToken();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      // Guess MediaType from file extension
      final ext = file.path.split('.').last.toLowerCase();
      MediaType mediaType;
      if (ext == 'png') {
        mediaType = MediaType('image', 'png');
      } else if (ext == 'webp') {
        mediaType = MediaType('image', 'webp');
      } else if (ext == 'gif') {
        mediaType = MediaType('image', 'gif');
      } else {
        mediaType = MediaType('image', 'jpeg'); // default fallback for jpg/jpeg
      }

      // Attach file with explicit content type
      final multipartFile = await http.MultipartFile.fromPath(
        fieldName,
        file.path,
        contentType: mediaType,
      );
      request.files.add(multipartFile);

      final streamedResponse = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint('[API] MULTIPART POST ${response.statusCode} $endpoint');
      return _handleResponse(response);
    } on TimeoutException {
      _handleError(TimeoutException('Timeout'));
    } catch (e) {
      _handleError(e);
    }
  }
}

/// Custom exception để phân biệt lỗi API với lỗi khác
class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}
