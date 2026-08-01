enum FailureKind {
  authentication,
  authorization,
  connectivity,
  configuration,
  network,
  notFound,
  serverError,
  timeout,
  validation,
  unknown,
}

class Failure {
  const Failure({
    required this.kind,
    required this.message,
    this.code,
    this.cause,
  });

  final FailureKind kind;
  final String message;
  final String? code;
  final Object? cause;
}
