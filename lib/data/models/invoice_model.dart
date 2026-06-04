class Invoice {
  final int id;
  final String invoiceCode;
  final double amount;
  final String paymentMethod;
  final String paymentStatus;
  final DateTime issuedDate;
  final String eventTitle;
  final String eventLocation;
  final DateTime eventStartTime;

  Invoice({
    required this.id,
    required this.invoiceCode,
    required this.amount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.issuedDate,
    required this.eventTitle,
    required this.eventLocation,
    required this.eventStartTime,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      id: json['id'] ?? 0,
      invoiceCode: json['invoiceCode'] ?? '',
      amount: (json['amount'] ?? 0.0).toDouble(),
      paymentMethod: json['paymentMethod'] ?? 'VietQR',
      paymentStatus: json['paymentStatus'] ?? 'Success',
      issuedDate: DateTime.parse(json['issuedDate']).toLocal(),
      eventTitle: json['eventTitle'] ?? '',
      eventLocation: json['eventLocation'] ?? '',
      eventStartTime: DateTime.parse(json['eventStartTime']).toLocal(),
    );
  }
}
