import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

/// The value of a successful [result]. Fails the test when it is a failure.
T valueOf<T>(Result<T, AppError> result) => switch (result) {
  Success(:final value) => value,
  Failure(:final error) => throw StateError('Expected a success, got $error'),
};

/// The error of a failed [result]. Fails the test when it is a success.
AppError errorOf<T>(Result<T, AppError> result) => switch (result) {
  Failure(:final error) => error,
  Success(:final value) => throw StateError('Expected a failure, got $value'),
};
