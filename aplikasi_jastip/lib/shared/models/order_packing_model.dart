import 'package:equatable/equatable.dart';

class OrderPackingModel extends Equatable {
  final String id;
  final String orderId;
  final String packingDetailId;
  final bool isPacked;
  final DateTime? packedAt;

  const OrderPackingModel({
    required this.id,
    required this.orderId,
    required this.packingDetailId,
    this.isPacked = false,
    this.packedAt,
  });

  OrderPackingModel copyWith({
    String? id,
    String? orderId,
    String? packingDetailId,
    bool? isPacked,
    DateTime? packedAt,
  }) {
    return OrderPackingModel(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      packingDetailId: packingDetailId ?? this.packingDetailId,
      isPacked: isPacked ?? this.isPacked,
      packedAt: packedAt ?? this.packedAt,
    );
  }

  factory OrderPackingModel.fromMap(Map<String, dynamic> map) {
    return OrderPackingModel(
      id: map['id']?.toString() ?? '',
      orderId: map['order_id']?.toString() ?? '',
      packingDetailId: map['packing_detail_id']?.toString() ?? '',
      isPacked: map['is_packed'] == true,
      packedAt: map['packed_at'] != null ? DateTime.tryParse(map['packed_at'].toString()) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'order_id': orderId,
      'packing_detail_id': packingDetailId,
      'is_packed': isPacked,
      'packed_at': packedAt?.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [id, orderId, packingDetailId, isPacked, packedAt];
}
