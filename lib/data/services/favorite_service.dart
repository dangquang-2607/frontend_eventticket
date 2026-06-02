import '../api/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/event_model.dart';

class FavoriteService {
  static String get _baseUrl => "${AppConstants.apiBaseUrl}/favorites";

  /// Lấy danh sách sự kiện yêu thích
  static Future<List<Event>> getFavorites() async {
    try {
      final data = await ApiClient.get(_baseUrl);
      final List<dynamic> jsonList = data is List ? data : [];
      return jsonList.map((e) => Event.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Lấy danh sách ID các sự kiện đã yêu thích
  static Future<List<int>> getFavoriteIds() async {
    try {
      final data = await ApiClient.get("$_baseUrl/ids");
      final List<dynamic> jsonList = data is List ? data : [];
      return List<int>.from(jsonList);
    } catch (_) {
      return [];
    }
  }

  /// Thêm sự kiện vào danh sách yêu thích
  static Future<bool> addFavorite(int eventId) async {
    try {
      await ApiClient.post("$_baseUrl/$eventId");
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Xóa sự kiện khỏi danh sách yêu thích
  static Future<bool> removeFavorite(int eventId) async {
    try {
      await ApiClient.delete("$_baseUrl/$eventId");
      return true;
    } catch (_) {
      return false;
    }
  }
}
