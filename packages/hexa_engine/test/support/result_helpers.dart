import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

/// The value of [result], failing the test when it is a failure.
T successOf<T, E extends Object>(Result<T, E> result) => switch (result) {
  Success(:final value) => value,
  Failure(:final error) => fail('expected a success but got $error'),
};

/// The error of [result], failing the test when it is a success.
E failureOf<T, E extends Object>(Result<T, E> result) => switch (result) {
  Success(:final value) => fail('expected a failure but got $value'),
  Failure(:final error) => error,
};
