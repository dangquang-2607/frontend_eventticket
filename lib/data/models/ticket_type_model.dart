class TicketTypeModel {
  final int id;
  final String name;
  final String description;
  final double price;
  final int quantity;
  final int quantitySold;
  final int eventId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime startSaleDate;
  final DateTime endSaleDate;
  final bool isActive;

  TicketTypeModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.quantity,
    required this.quantitySold,
    required this.eventId,
    required this.createdAt,
    required this.updatedAt,
    required this.startSaleDate,
    required this.endSaleDate,
    required this.isActive,
  });

  int get remaining => quantity - quantitySold;

  factory TicketTypeModel.fromJson(Map<String, dynamic> json) {
    return TicketTypeModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      quantity: json['quantity'] ?? 0,
      quantitySold: json['quantitySold'] ?? 0,
      eventId: json['eventId'] ?? 0,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt']).toLocal()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt']).toLocal()
          : DateTime.now(),
      startSaleDate: json['startSaleDate'] != null
          ? DateTime.parse(json['startSaleDate']).toLocal()
          : DateTime.now(),
      endSaleDate: json['endSaleDate'] != null
          ? DateTime.parse(json['endSaleDate']).toLocal()
          : DateTime.now().add(const Duration(days: 30)),
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'price': price,
    'quantity': quantity,
    'quantitySold': quantitySold,
    'eventId': eventId,
    'startSaleDate': startSaleDate.toIso8601String(),
    'endSaleDate': endSaleDate.toIso8601String(),
    'isActive': isActive,
  };

  TicketTypeModel copyWith({
    int? id,
    String? name,
    String? description,
    double? price,
    int? quantity,
    int? quantitySold,
    int? eventId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? startSaleDate,
    DateTime? endSaleDate,
    bool? isActive,
  }) {
    return TicketTypeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      quantitySold: quantitySold ?? this.quantitySold,
      eventId: eventId ?? this.eventId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      startSaleDate: startSaleDate ?? this.startSaleDate,
      endSaleDate: endSaleDate ?? this.endSaleDate,
      isActive: isActive ?? this.isActive,
    );
  }
}
