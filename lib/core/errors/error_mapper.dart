import 'app_exception.dart';
import 'failure.dart';

abstract final class ErrorMapper {
  static Failure map(Object error) {
    return switch (error) {
      ConfigurationException() => Failure(
        kind: FailureKind.configuration,
        message: error.message,
        cause: error.cause,
      ),
      TransportException() => Failure(
        kind: FailureKind.connectivity,
        message: error.message,
        cause: error.cause,
      ),
      RepositoryException() => Failure(
        kind: FailureKind.unknown,
        message: error.message,
        cause: error.cause,
      ),
      _ => Failure(
        kind: FailureKind.unknown,
        message: 'Something went wrong.',
        cause: error,
      ),
    };
  }
}
