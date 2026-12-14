import 'package:equatable/equatable.dart';

class TripModel extends Equatable {
  final String id;
  final String tripName;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final String status; // 'active', 'packing', 'completed'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TripModel({
    required this.id,
    required this.tripName,
    required this.destination,
    required this.startDate,
    required this.endDate,
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  bool get isActive => status == 'active';
  bool get isPacking => status == 'packing';
  bool get isCompleted => status == 'completed';

  TripModel copyWith({
    String? id,
    String? tripName,
    String? destination,
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TripModel(
      id: id ?? this.id,
      tripName: tripName ?? this.tripName,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory TripModel.fromMap(Map<String, dynamic> map) {
    return TripModel(
      id: map['id']?.toString() ?? '',
      tripName: map['trip_name']?.toString() ?? '',
      destination: map['destination']?.toString() ?? '',
      startDate: DateTime.tryParse(map['start_date']?.toString() ?? '') ?? DateTime.now(),
      endDate: DateTime.tryParse(map['end_date']?.toString() ?? '') ?? DateTime.now(),
      status: map['status']?.toString() ?? 'active',
      createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'].toString()) : null,
      updatedAt: map['updated_at'] != null ? DateTime.tryParse(map['updated_at'].toString()) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'trip_name': tripName,
      'destination': destination,
      'start_date': "${startDate.year.toString().padLeft(4, '0')}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}",
      'end_date': "${endDate.year.toString().padLeft(4, '0')}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}",
      'status': status,
    };
  }

  @override
  List<Object?> get props => [id, tripName, destination, startDate, endDate, status, createdAt, updatedAt];
}
