import 'package:equatable/equatable.dart';

class SheetExportModel extends Equatable {
  final String id;
  final String tripId;
  final String googleEmail;
  final String spreadsheetId;
  final DateTime? lastExportedAt;
  final String? dataHash;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SheetExportModel({
    required this.id,
    required this.tripId,
    required this.googleEmail,
    required this.spreadsheetId,
    this.lastExportedAt,
    this.dataHash,
    this.createdAt,
    this.updatedAt,
  });

  bool get hasExportedData => dataHash != null && dataHash!.trim().isNotEmpty;

  String get spreadsheetUrl =>
      'https://docs.google.com/spreadsheets/d/$spreadsheetId';

  SheetExportModel copyWith({
    String? id,
    String? tripId,
    String? googleEmail,
    String? spreadsheetId,
    DateTime? lastExportedAt,
    String? dataHash,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SheetExportModel(
      id: id ?? this.id,
      tripId: tripId ?? this.tripId,
      googleEmail: googleEmail ?? this.googleEmail,
      spreadsheetId: spreadsheetId ?? this.spreadsheetId,
      lastExportedAt: lastExportedAt ?? this.lastExportedAt,
      dataHash: dataHash ?? this.dataHash,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory SheetExportModel.fromMap(Map<String, dynamic> map) {
    return SheetExportModel(
      id: map['id']?.toString() ?? '',
      tripId: map['trip_id']?.toString() ?? '',
      googleEmail: map['google_email']?.toString() ?? '',
      spreadsheetId: map['spreadsheet_id']?.toString() ?? '',
      lastExportedAt: map['last_exported_at'] != null
          ? DateTime.tryParse(map['last_exported_at'].toString())
          : null,
      dataHash: map['data_hash']?.toString(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'trip_id': tripId,
      'google_email': googleEmail,
      'spreadsheet_id': spreadsheetId,
      'last_exported_at': lastExportedAt?.toUtc().toIso8601String(),
      'data_hash': dataHash,
    };
  }

  @override
  List<Object?> get props => [
        id,
        tripId,
        googleEmail,
        spreadsheetId,
        lastExportedAt,
        dataHash,
        createdAt,
        updatedAt,
      ];
}
