import 'package:equatable/equatable.dart';

class CustomerModel extends Equatable {
  final String id;
  final String name;
  final String phoneNumber;
  final String? address;
  final String? shippingPreference;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CustomerModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.address,
    this.shippingPreference,
    this.createdAt,
    this.updatedAt,
  });

  CustomerModel copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? address,
    String? shippingPreference,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      address: address ?? this.address,
      shippingPreference: shippingPreference ?? this.shippingPreference,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory CustomerModel.fromMap(Map<String, dynamic> map) {
    return CustomerModel(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      phoneNumber: map['phone_number']?.toString() ?? '',
      address: map['address']?.toString(),
      shippingPreference: map['shipping_preference']?.toString() ?? 'JNE Regular',
      createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'].toString()) : null,
      updatedAt: map['updated_at'] != null ? DateTime.tryParse(map['updated_at'].toString()) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      'phone_number': phoneNumber,
      'address': address,
      'shipping_preference': shippingPreference,
    };
  }

  @override
  List<Object?> get props => [id, name, phoneNumber, address, shippingPreference, createdAt, updatedAt];
}
