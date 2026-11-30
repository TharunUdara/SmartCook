/// Base exception class for domain and service errors in SmartCook.
class AppException implements Exception {
  const AppException(this.message, {this.code, this.isRetryable = true});

  final String message;
  final String? code;
  final bool isRetryable;

  @override
  String toString() => 'AppException($code): $message';
}

class NetworkException extends AppException {
  const NetworkException([
    super.message =
        'No internet connection. Please check your network and try again.',
  ]) : super(code: 'network-error', isRetryable: true);
}

class AiGenerationException extends AppException {
  const AiGenerationException(
    super.message, {
    super.code = 'ai-error',
    super.isRetryable = true,
  });
}

class AuthFailureException extends AppException {
  const AuthFailureException(super.message, {super.code = 'auth-error'})
    : super(isRetryable: false);
}

class StorageException extends AppException {
  const StorageException(
    super.message, {
    super.code = 'storage-error',
    super.isRetryable = true,
  });
}

String userFacingErrorMessage(Object? error, {required String fallback}) {
  return error is AppException ? error.message : fallback;
}
