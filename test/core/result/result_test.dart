import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/core/errors/failure.dart';
import 'package:smart_hourglass/core/result/result.dart';

void main() {
  group('Result', () {
    group('Success', () {
      test('fold calls onSuccess with the wrapped value', () {
        const result = Success(42);
        final out = result.fold(
          onSuccess: (v) => 'got $v',
          onFailure: (_) => 'error',
        );
        expect(out, 'got 42');
      });

      test('Success<void> is representable and folds correctly', () {
        const result = Success<void>(null);
        final out = result.fold(
          onSuccess: (_) => true,
          onFailure: (_) => false,
        );
        expect(out, isTrue);
      });

      test('Success value is preserved through fold', () {
        const result = Success('hello');
        result.fold(
          onSuccess: (v) => expect(v, 'hello'),
          onFailure: (_) => fail('Should not reach onFailure'),
        );
      });
    });

    group('Error', () {
      test('fold calls onFailure with the Failure', () {
        const failure = Failure(
          kind: FailureKind.notFound,
          message: 'Device not found',
        );
        const result = Error<int>(failure);
        final out = result.fold(
          onSuccess: (_) => 'ok',
          onFailure: (f) => 'failed: ${f.message}',
        );
        expect(out, 'failed: Device not found');
      });

      test('Error never reaches onSuccess branch', () {
        const result = Error<String>(
          Failure(kind: FailureKind.network, message: 'No internet'),
        );
        result.fold(
          onSuccess: (_) => fail('Should not reach onSuccess'),
          onFailure: (f) => expect(f.kind, FailureKind.network),
        );
      });

      test('Failure.kind and message are accessible', () {
        const failure = Failure(
          kind: FailureKind.authentication,
          message: 'Invalid credentials',
          code: 'AUTH_001',
        );
        expect(failure.kind, FailureKind.authentication);
        expect(failure.message, 'Invalid credentials');
        expect(failure.code, 'AUTH_001');
      });
    });

    group('switch exhaustiveness', () {
      // Verifies that both branches are genuinely sealed — any new subclass
      // would cause a compile error.
      test('switch on Success returns the correct arm', () {
        final Result<int> r = const Success(99);
        final label = switch (r) {
          Success(:final value) => 'success: $value',
          Error(:final failure) => 'error: ${failure.message}',
        };
        expect(label, 'success: 99');
      });

      test('switch on Error returns the correct arm', () {
        final Result<int> r = const Error(
          Failure(kind: FailureKind.timeout, message: 'timed out'),
        );
        final label = switch (r) {
          Success() => 'success',
          Error(:final failure) => 'error: ${failure.kind.name}',
        };
        expect(label, 'error: timeout');
      });
    });
  });
}
