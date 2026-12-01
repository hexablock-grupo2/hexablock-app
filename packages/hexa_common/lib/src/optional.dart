/// A value that may be absent.
///
/// Used instead of nullable types (`T?`) in public signatures, so that
/// "there may be no value" is part of the type and the caller has to handle
/// both cases. Read it with a `switch` over [Present] and [Empty].
///
/// Bounded generic: `T extends Object` forbids `Optional<int?>`. Absence then
/// has exactly one representation ([Empty]) and never "present, but null".
sealed class Optional<T extends Object> {
  const Optional();

  /// An optional that holds [value].
  const factory Optional.of(T value) = Present<T>;

  /// An optional that holds nothing.
  const factory Optional.empty() = Empty<T>;

  /// Whether this optional holds a value.
  bool get isPresent;
}

/// An [Optional] that holds a value.
final class Present<T extends Object> extends Optional<T> {
  const Present(this.value);

  final T value;

  @override
  bool get isPresent => true;

  @override
  bool operator ==(Object other) => other is Present<T> && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Optional.of($value)';
}

/// An [Optional] that holds nothing.
final class Empty<T extends Object> extends Optional<T> {
  const Empty();

  @override
  bool get isPresent => false;

  @override
  bool operator ==(Object other) => other is Empty<T>;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'Optional.empty()';
}
