import '../api/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/invoice_model.dart';

class InvoiceService {
  static String get _baseUrl => "${AppConstants.apiBaseUrl}/invoices";

  /// Lấy danh sách hóa đơn của người dùng hiện tại
  static Future<List<Invoice>> getMyInvoices() async {
    try {
      final data = await ApiClient.get(_baseUrl);
      final List<dynamic> jsonList = data is List ? data : [];
      return jsonList.map((e) => Invoice.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }
}
