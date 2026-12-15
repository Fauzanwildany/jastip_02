import 'package:equatable/equatable.dart';

class OrderModel extends Equatable {
  final String id;
  final String tripId;
  final String customerId;
  final String itemName;
  final String? category;
  final String? screenshotUrl;
  final double basePrice;
  final double serviceFee;
  final double? itemWeightKg;
  final String riskLevel; // 'Normal', 'Fragile', 'High Risk', 'Hard to Find'
  final String? notes;
  final DateTime liveDate;
  final String status; // 'Pending', 'Bought', 'Out of Stock', 'Packed'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Joined Customer Information
  final String? customerName;
  final String? customerPhone;

  // Packed State from order_packing
  final bool isPacked;

  const OrderModel({
    required this.id,
    required this.tripId,
    required this.customerId,
    required this.itemName,
    this.category,
    this.screenshotUrl,
    required this.basePrice,
    required this.serviceFee,
    this.itemWeightKg,
    this.riskLevel = 'Normal',
    this.notes,
    required this.liveDate,
    this.status = 'Pending',
    this.createdAt,
    this.updatedAt,
    this.customerName,
    this.customerPhone,
    this.isPacked = false,
  });

  /// Total customer item price = base_price + service_fee
  double get totalItemPrice => basePrice + serviceFee;

  bool get isBought => status == 'Bought';
  bool get isPending => status == 'Pending';
  bool get isOutOfStock => status == 'Out of Stock';
  bool get isStatusPacked => status == 'Packed';

  OrderModel copyWith({
    String? id,
    String? tripId,
    String? customerId,
    String? itemName,
    String? category,
    String? screenshotUrl,
    double? basePrice,
    double? serviceFee,
    double? itemWeightKg,
    String? riskLevel,
    String? notes,
    DateTime? liveDate,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? customerName,
    String? customerPhone,
    bool? isPacked,
  }) {
    return OrderModel(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      customerId: customerId ?? this.customerId,
      itemName: itemName ?? this.itemName,
      category: category ?? this.category,
      screenshotUrl: screenshotUrl ?? this.screenshotUrl,
      basePrice: basePrice ?? this.basePrice,
      serviceFee: serviceFee ?? this.serviceFee,
      itemWeightKg: itemWeightKg ?? this.itemWeightKg,
      riskLevel: riskLevel ?? this.riskLevel,
      notes: notes ?? this.notes,
      liveDate: liveDate ?? this.liveDate,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      isPacked: isPacked ?? this.isPacked,
    );
  }

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    // Check if customer relation was joined
    String? cName;
    String? cPhone;
    if (map['customers'] != null && map['customers'] is Map) {
      cName = map['customers']['name']?.toString();
      cPhone = map['customers']['phone_number']?.toString();
    }

    return OrderModel(
      id: map['id']?.toString() ?? '',
      tripId: map['trip_id']?.toString() ?? '',
      customerId: map['customer_id']?.toString() ?? '',
      itemName: map['item_name']?.toString() ?? '',
      category: map['category']?.toString(),
      screenshotUrl: map['screenshot_url']?.toString(),
      basePrice: (map['base_price'] is num)
          ? (map['base_price'] as num).toDouble()
          : double.tryParse(map['base_price']?.toString() ?? '0') ?? 0.0,
      serviceFee: (map['service_fee'] is num)
          ? (map['service_fee'] as num).toDouble()
          : double.tryParse(map['service_fee']?.toString() ?? '0') ?? 0.0,
      itemWeightKg: (map['item_weight_kg'] is num)
          ? (map['item_weight_kg'] as num).toDouble()
          : double.tryParse(map['item_weight_kg']?.toString() ?? ''),
      riskLevel: map['risk_level']?.toString() ?? 'Normal',
      notes: map['notes']?.toString(),
      liveDate: DateTime.tryParse(map['live_date']?.toString() ?? '') ??
          DateTime.now(),
      status: map['status']?.toString() ?? 'Pending',
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString())
          : null,
      customerName: cName ?? map['customer_name']?.toString(),
      customerPhone: cPhone ?? map['customer_phone']?.toString(),
      isPacked: map['is_packed'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'trip_id': tripId,
      'customer_id': customerId,
      'item_name': itemName,
      'category': category,
      'screenshot_url': screenshotUrl,
      'base_price': basePrice,
      'service_fee': serviceFee,
      if (itemWeightKg != null) 'item_weight_kg': itemWeightKg,
      'risk_level': riskLevel,
      'notes': notes,
      'live_date':
          "${liveDate.year.toString().padLeft(4, '0')}-${liveDate.month.toString().padLeft(2, '0')}-${liveDate.day.toString().padLeft(2, '0')}",
      'status': status,
    };
  }

  @override
  List<Object?> get props => [
        id,
        tripId,
        customerId,
        itemName,
        category,
        screenshotUrl,
        basePrice,
        serviceFee,
        itemWeightKg,
        riskLevel,
        notes,
        liveDate,
        status,
        createdAt,
        updatedAt,
        customerName,
        customerPhone,
        isPacked,
      ];
}
