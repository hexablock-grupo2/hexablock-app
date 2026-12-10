import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

/// Expects [result] to be the failure that says saved data cannot be read.
void expectUnreadable<T>(Result<T, AppError> result) {
  switch (result) {
    case Failure(:final error):
      expect(error, AdapterErrors.unreadableData);
    case Success(:final value):
      fail('Expected unreadable data, got a success: $value');
  }
}

/// The value of a successful [result]. Fails the test when it is a failure.
T valueOf<T>(Result<T, AppError> result) => switch (result) {
  Success(:final value) => value,
  Failure(:final error) => throw StateError('Expected a success, got $error'),
};

/// Stops the test with a clear message when a setup step failed, so the
/// Arrange part never relies on `expect`.
void requireSuccess<T, E extends Object>(Result<T, E> result) {
  if (result case Failure(:final error)) {
    throw StateError('A setup step failed: $error');
  }
}

/// Waits for [pending] and requires it to be a success.
Future<void> mustSucceed<T, E extends Object>(
  Future<Result<T, E>> pending,
) async => requireSuccess(await pending);

/// Waits for [pending] and requires it to be a failure: a setup step that
/// is meant to go wrong, such as a write on a device that is full.
Future<void> mustFail<T, E extends Object>(Future<Result<T, E>> pending) async {
  if (await pending case Success(:final value)) {
    throw StateError('A setup step should have failed, but gave $value');
  }
}

/// The error of a failed [result]. Fails the test when it is a success.
AppError errorOf<T>(Result<T, AppError> result) => switch (result) {
  Failure(:final error) => error,
  Success(:final value) => throw StateError('Expected a failure, got $value'),
};
