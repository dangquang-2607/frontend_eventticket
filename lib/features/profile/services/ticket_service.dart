import 'package:event_ticket_app/core/network/api_client.dart';
import 'package:event_ticket_app/core/constants/api_constants.dart';
import 'package:event_ticket_app/features/profile/models/ticket_type_model.dart';

class TicketService {
  // ─── TICKET TYPES ──────────────────────────────────────────────────────────

  /// GET /api/events/{eventId}/ticket-types
  static Future<List<TicketTypeModel>> getTicketTypesByEvent(
    int eventId,
  ) async {
    final data = await ApiClient.get(
      '${AppConstants.eventsEndpoint}/$eventId/ticket-types',
    );
    final list = _toList(data);
    return list.map((e) => TicketTypeModel.fromJson(e)).toList();
  }

  /// GET /api/ticket-types/{id}
  static Future<TicketTypeModel> getTicketTypeById(int id) async {
    final data = await ApiClient.get('${AppConstants.ticketTypesEndpoint}/$id');
    return TicketTypeModel.fromJson(data as Map<String, dynamic>);
  }

  /// POST /api/events/{eventId}/ticket-types
  static Future<TicketTypeModel> createTicketType(
    int eventId, {
    required String name,
    required double price,
    required int quantity,
    required DateTime startSaleDate,
    required DateTime endSaleDate,
    String description = '',
    bool isActive = true,
  }) async {
    final data = await ApiClient.post(
      '${AppConstants.eventsEndpoint}/$eventId/ticket-types',
      body: {
        'name': name,
        'description': description,
        'price': price,
        'quantity': quantity,
        'startSaleDate': startSaleDate.toIso8601String(),
        'endSaleDate': endSaleDate.toIso8601String(),
        'isActive': isActive,
      },
    );
    return TicketTypeModel.fromJson(data as Map<String, dynamic>);
  }

  /// PUT /api/ticket-types/{id}
  static Future<TicketTypeModel> updateTicketType(
    int id, {
    String? name,
    double? price,
    int? quantity,
    String? description,
    DateTime? startSaleDate,
    DateTime? endSaleDate,
    bool? isActive,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (price != null) body['price'] = price;
    if (quantity != null) body['quantity'] = quantity;
    if (description != null) body['description'] = description;
    if (startSaleDate != null) body['startSaleDate'] = startSaleDate.toIso8601String();
    if (endSaleDate != null) body['endSaleDate'] = endSaleDate.toIso8601String();
    if (isActive != null) body['isActive'] = isActive;

    final data = await ApiClient.put(
      '${AppConstants.ticketTypesEndpoint}/$id',
      body: body,
    );
    return TicketTypeModel.fromJson(data as Map<String, dynamic>);
  }

  /// DELETE /api/ticket-types/{id}
  static Future<void> deleteTicketType(int id) async {
    await ApiClient.delete('${AppConstants.ticketTypesEndpoint}/$id');
  }

  // ─── TICKETS (Removed as TicketModel is deprecated, now we fetch EventRegistrations) ───

  // ─── STATISTICS ────────────────────────────────────────────────────────────

  /// GET /api/admin/statistics/revenue — Thống kê tổng doanh thu
  static Future<Map<String, dynamic>> getRevenue() async {
    final data = await ApiClient.get(AppConstants.statisticsRevenueEndpoint);
    if (data is Map<String, dynamic>) return data;
    return {};
  }

  /// GET /api/admin/statistics/events/{id}/revenue — Doanh thu theo sự kiện
  static Future<Map<String, dynamic>> getEventRevenue(int eventId) async {
    final data = await ApiClient.get(
      '${AppConstants.statisticsEventsEndpoint}/$eventId/revenue',
    );
    if (data is Map<String, dynamic>) return data;
    return {};
  }

  // ─── HELPERS ───────────────────────────────────────────────────────────────

  static List<dynamic> _toList(dynamic data) {
    if (data is List) return data;
    if (data is Map<String, dynamic>) {
      for (final key in ['items', 'data', 'tickets', 'ticketTypes', 'result']) {
        if (data[key] is List) return data[key] as List;
      }
    }
    return [];
  }
}
