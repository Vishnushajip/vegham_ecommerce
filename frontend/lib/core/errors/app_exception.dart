class AppException implements Exception {
  const AppException({
    required this.message,
    this.statusCode,
    this.errorCode = 'APPLICATION_ERROR',
  });

  final String message;
  final int? statusCode;
  final String errorCode;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNetworkError =>
      errorCode == 'NO_INTERNET' || errorCode == 'TIMEOUT';

  @override
  String toString() => message;
}
