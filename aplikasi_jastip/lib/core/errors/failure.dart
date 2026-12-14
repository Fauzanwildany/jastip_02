import 'package:equatable/equatable.dart';

/// Clean failure representation for presentation layer.
class Failure extends Equatable {
  final String message;
  final String? code;

  const Failure(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];

  @override
  String toString() => message;
}
