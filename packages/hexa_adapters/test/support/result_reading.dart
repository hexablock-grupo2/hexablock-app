import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

/// The value of a successful [result]; a failure fails the test.
T valueOf<T>(Result<T, AppError> result) => switch (result) {
  Success(:final value) => value,
  Failure(:final error) => throw StateError('Expected a success, got $error'),
};

/// The error of a failed [result]; a success fails the test.
AppError errorOf<T>(Result<T, AppError> result) => switch (result) {
  Success(:final value) => throw StateError('Expected a failure, got $value'),
  Failure(:final error) => error,
};
