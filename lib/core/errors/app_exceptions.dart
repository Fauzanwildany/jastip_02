/// Custom application exceptions with user-friendly Indonesian messages.
class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic details;

  const AppException(this.message, {this.code, this.details});

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'Tidak ada koneksi internet. Periksa jaringan Anda.'])
      : super(code: 'NETWORK_ERROR');
}

class ServerException extends AppException {
  const ServerException([super.message = 'Terjadi kesalahan pada server. Coba beberapa saat lagi.'])
      : super(code: 'SERVER_ERROR');
}

class AuthException extends AppException {
  const AuthException([super.message = 'Email atau kata sandi tidak valid.'])
      : super(code: 'AUTH_ERROR');
}

class ValidationException extends AppException {
  const ValidationException(super.message)
      : super(code: 'VALIDATION_ERROR');
}

class StorageUploadException extends AppException {
  const StorageUploadException([super.message = 'Gagal mengunggah foto ke storage.'])
      : super(code: 'STORAGE_UPLOAD_ERROR');
}

class DuplicateDataException extends AppException {
  const DuplicateDataException([super.message = 'Data sudah terdaftar sebelumnya.'])
      : super(code: 'DUPLICATE_ERROR');
}

class NotFoundException extends AppException {
  const NotFoundException([super.message = 'Data tidak ditemukan.'])
      : super(code: 'NOT_FOUND_ERROR');
}
