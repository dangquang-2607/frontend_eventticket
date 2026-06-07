import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:event_ticket_app/features/shared/services/favorite_service.dart';
import 'package:event_ticket_app/features/events/services/event_service.dart';
import 'package:event_ticket_app/features/events/models/event_model.dart';

class FavoriteController extends GetxController {
  // Observable state
  final RxList<Event> favoriteEvents = <Event>[].obs;
  final RxSet<int> favoriteIds = <int>{}.obs;
  final RxBool isLoading = true.obs;

  @override
  Future<void> onInit() async {
    super.onInit();
    loadFavorites();
  }

  /// Tải danh sách yêu thích từ API
  Future<void> loadFavorites() async {
    try {
      isLoading.value = true;

      // Lấy danh sách ID yêu thích
      final ids = await FavoriteService.getFavoriteIds();

      if (ids.isEmpty) {
        favoriteIds.clear();
        favoriteEvents.clear();
        return;
      }

      // Lấy tất cả sự kiện và filter theo ID yêu thích
      final allEvents = await EventService.getEvents();
      final filtered = allEvents
          .where((event) => ids.contains(event.id))
          .toList();

      // Update state
      favoriteIds.clear();
      favoriteIds.addAll(ids);
      favoriteEvents.value = filtered;
    } catch (e) {
      debugPrint('[FavoriteController] loadFavorites() error: $e');
      favoriteEvents.clear();
      favoriteIds.clear();
    } finally {
      isLoading.value = false;
    }
  }

  /// Thêm sự kiện vào yêu thích (optimistic update)
  Future<bool> addFavorite(Event event) async {
    final eventId = event.id!;
    try {
      // Optimistic update
      favoriteIds.add(eventId);
      if (!favoriteEvents.any((e) => e.id == eventId)) {
        favoriteEvents.add(event);
      }

      final success = await FavoriteService.addFavorite(eventId);

      if (!success) {
        // Revert nếu API fail
        favoriteIds.remove(eventId);
        favoriteEvents.removeWhere((e) => e.id == eventId);
        debugPrint('[FavoriteController] addFavorite($eventId) API failed');
        return false;
      }

      return true;
    } catch (e) {
      debugPrint('[FavoriteController] addFavorite() error: $e');
      // Revert optimistic update
      favoriteIds.remove(eventId);
      favoriteEvents.removeWhere((e) => e.id == eventId);
      return false;
    }
  }

  /// Xóa sự kiện khỏi yêu thích (optimistic update)
  Future<bool> removeFavorite(int eventId) async {
    // Backup trước khi xóa để rollback nếu cần
    final removedEvent = favoriteEvents.firstWhereOrNull(
      (e) => e.id == eventId,
    );

    try {
      // Optimistic update
      favoriteIds.remove(eventId);
      favoriteEvents.removeWhere((e) => e.id == eventId);

      final success = await FavoriteService.removeFavorite(eventId);

      if (!success) {
        // Rollback
        await loadFavorites();
        debugPrint('[FavoriteController] removeFavorite($eventId) API failed');
        return false;
      }

      return true;
    } catch (e) {
      debugPrint('[FavoriteController] removeFavorite() error: $e');
      // Rollback optimistic update
      if (removedEvent != null) {
        favoriteIds.add(eventId);
        favoriteEvents.add(removedEvent);
      }
      return false;
    }
  }

  /// Kiểm tra sự kiện có yêu thích không
  bool isFavorite(int eventId) => favoriteIds.contains(eventId);

  /// Làm sạch dữ liệu khi đăng xuất
  void clearData() {
    favoriteIds.clear();
    favoriteEvents.clear();
  }

  /// Toggle yêu thích (add hoặc remove)
  Future<bool> toggleFavorite(Event event) async {
    if (isFavorite(event.id!)) {
      return removeFavorite(event.id!);
    } else {
      return addFavorite(event);
    }
  }
}
