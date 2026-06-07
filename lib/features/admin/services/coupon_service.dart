import 'package:event_ticket_app/core/network/api_client.dart';
import 'package:event_ticket_app/core/constants/api_constants.dart';
import 'package:event_ticket_app/features/admin/models/coupon_model.dart';

/// Service quản lý mã giảm giá dành cho Organizer
class CouponService {
  static String get _baseUrl => "${AppConstants.apiBaseUrl}/coupons";

  /// Lấy danh sách tất cả các coupon
  static Future<List<CouponModel>> getCoupons() async {
    final data = await ApiClient.get(_baseUrl);
    if (data is List) {
      return data.map((item) => CouponModel.fromJson(item)).toList();
    }
    return [];
  }

  /// Lấy chi tiết coupon theo ID
  static Future<CouponModel> getCouponDetail(int id) async {
    final data = await ApiClient.get('$_baseUrl/$id');
    return CouponModel.fromJson(data as Map<String, dynamic>);
  }

  /// Tạo coupon mới
  static Future<CouponModel> createCoupon(CouponModel coupon) async {
    final body = coupon.toJson();
    // Remove ID for creation so backend increments it
    body.remove('id');
    body.remove('createdAt');
    final data = await ApiClient.post(_baseUrl, body: body);
    return CouponModel.fromJson(data as Map<String, dynamic>);
  }

  /// Cập nhật coupon
  static Future<CouponModel> updateCoupon(int id, CouponModel coupon) async {
    final body = coupon.toJson();
    body.remove('createdAt');
    final data = await ApiClient.put('$_baseUrl/$id', body: body);
    return CouponModel.fromJson(data as Map<String, dynamic>);
  }

  /// Xóa coupon
  static Future<void> deleteCoupon(int id) async {
    await ApiClient.delete('$_baseUrl/$id');
  }
}
