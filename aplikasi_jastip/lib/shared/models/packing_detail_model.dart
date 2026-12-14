import 'package:equatable/equatable.dart';

class PackingDetailModel extends Equatable {
  final String id;
  final String tripId;
  final String customerId;
  final double finalWeight;
  final String packingStatus; // 'Pending', 'In Progress', 'Completed'
  final DateTime? packedAt;
  final DateTime? updatedAt;

  const PackingDetailModel({
    required this.id,
    required this.tripId,
    required this.customerId,
    this.finalWeight = 0.0,
    this.packingStatus = 'Pending',
    this.packedAt,
    this.updatedAt,
  });

  bool get isCompleted => packingStatus == 'Completed';
  bool get isInProgress => packingStatus == 'In Progress';
  bool get isPending => packingStatus == 'Pending';

  PackingDetailModel copyWith({
    String? id,
    String? tripId,
    String? customerId,
    double? finalWeight,
    String? packingStatus,
    DateTime? packedAt,
    DateTime? updatedAt,
  }) {
    return PackingDetailModel(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      customerId: customerId ?? this.customerId,
      finalWeight: finalWeight ?? this.finalWeight,
      packingStatus: packingStatus ?? this.packingStatus,
      packedAt: packedAt ?? this.packedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory PackingDetailModel.fromMap(Map<String, dynamic> map) {
    return PackingDetailModel(
      id: map['id']?.toString() ?? '',
      tripId: map['trip_id']?.toString() ?? '',
      customerId: map['customer_id']?.toString() ?? '',
      finalWeight: (map['final_weight'] is num)
          ? (map['final_weight'] as num).toDouble()
          : double.tryParse(map['final_weight']?.toString() ?? '0') ?? 0.0,
      packingStatus: map['packing_status']?.toString() ?? 'Pending',
      packedAt: map['packed_at'] != null ? DateTime.tryParse(map['packed_at'].toString()) : null,
      updatedAt: map['updated_at'] != null ? DateTime.tryParse(map['updated_at'].toString()) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'trip_id': tripId,
      'customer_id': customerId,
      'final_weight': finalWeight,
      'packing_status': packingStatus,
      'packed_at': packedAt?.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [id, tripId, customerId, finalWeight, packingStatus, packedAt, updatedAt];
}
