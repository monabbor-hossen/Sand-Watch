sealed class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

final class ConfigurationException extends AppException {
  const ConfigurationException(super.message, {super.cause});
}

final class RepositoryException extends AppException {
  const RepositoryException(super.message, {super.cause});
}

final class TransportException extends AppException {
  const TransportException(super.message, {super.cause});
}
