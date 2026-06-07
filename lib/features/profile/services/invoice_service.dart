import 'package:flutter/foundation.dart';
import 'package:event_ticket_app/core/network/api_client.dart';
import 'package:event_ticket_app/core/constants/api_constants.dart';
import '../models/invoice_model.dart';

class InvoiceService {
  static String get _baseUrl => "${AppConstants.apiBaseUrl}/invoices";

  /// Lấy danh sách hóa đơn của người dùng hiện tại
  static Future<List<Invoice>> getMyInvoices() async {
    try {
      debugPrint('[InvoiceService] GET $_baseUrl');
      final data = await ApiClient.get(_baseUrl);
      debugPrint('[InvoiceService] Response type: ${data.runtimeType}, value: $data');

      if (data == null) return [];

      final List<dynamic> jsonList = data is List ? data : [];
      debugPrint('[InvoiceService] Parsed ${jsonList.length} invoices');

      return jsonList.map((e) => Invoice.fromJson(e as Map<String, dynamic>)).toList();
    } on ApiException catch (e) {
      debugPrint('[InvoiceService] ApiException ${e.statusCode}: ${e.message}');
      rethrow; // ném lại để UI có thể hiện lỗi
    } catch (e) {
      debugPrint('[InvoiceService] Unexpected error: $e');
      rethrow;
    }
  }
}
