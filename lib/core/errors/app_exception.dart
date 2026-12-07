/// Representasi error terstruktur dari lapisan jaringan maupun API.
class AppException implements Exception {
  const AppException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([
    super.message = 'Tidak dapat terhubung ke server. Periksa koneksi atau URL API.',
  ]);
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'Sesi Anda telah berakhir. Silakan masuk kembali.',
  ]) : super(statusCode: 401);
}

class ValidationException extends AppException {
  const ValidationException(super.message) : super(statusCode: 400);
}

class ConflictException extends AppException {
  const ConflictException(super.message) : super(statusCode: 409);
}

class NotFoundException extends AppException {
  const NotFoundException(super.message) : super(statusCode: 404);
}
