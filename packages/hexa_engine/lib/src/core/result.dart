/// The outcome of an operation that can fail for a known reason: a [Success]
/// with a value or a [Failure] with an error.
///
/// Used instead of throwing exceptions, so the possible failure is part of
/// the signature. Read it with a `switch` over [Success] and [Failure].
///
/// Bounded generic: `E extends Object`, because a failure always carries a
/// reason. `T` is not bounded, so an operation with nothing to return can use
/// `Result<void, E>`.
sealed class Result<T, E extends Object> {
  const Result();

  /// Whether the operation succeeded.
  bool get isSuccess;
}

/// A [Result] of an operation that succeeded.
final class Success<T, E extends Object> extends Result<T, E> {
  const Success(this.value);

  final T value;

  @override
  bool get isSuccess => true;

  @override
  bool operator ==(Object other) =>
      other is Success<T, E> && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Success($value)';
}

/// A [Result] of an operation that failed.
final class Failure<T, E extends Object> extends Result<T, E> {
  const Failure(this.error);

  final E error;

  @override
  bool get isSuccess => false;

  @override
  bool operator ==(Object other) =>
      other is Failure<T, E> && other.error == error;

  @override
  int get hashCode => error.hashCode;

  @override
  String toString() => 'Failure($error)';
}
