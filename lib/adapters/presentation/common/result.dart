// v0 `Result<T, E>` (ADR-0003, deviation D3: sealed class). Lives here until
// the shared kernel of hexa_engine exists; then this file is replaced by it.

/// Outcome of an operation: a [Success] with a value or a [Failure] with an
/// error. View models return it instead of throwing.
sealed class Result<T, E> {
  const Result();

  bool isSuccess() => this is Success<T, E>;
}

final class Success<T, E> extends Result<T, E> {
  const Success(this.value);

  final T value;
}

final class Failure<T, E> extends Result<T, E> {
  const Failure(this.error);

  final E error;
}
