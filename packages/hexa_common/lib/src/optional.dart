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

  /// Two present optionals are equal when their values are equal, whatever
  /// type argument each one has. Checking `other is Present<T>` instead would
  /// depend on which side is `this`: an `Optional<String>` is a
  /// `Present<Object>`, but an `Optional<Object>` is not a `Present<String>`.
  /// The values are compared with their own `==`, so a `NaN` is not equal to
  /// itself.
  @override
  bool operator ==(Object other) => other is Present && other.value == value;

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

  /// All empty optionals are equal, whatever type argument each one has: they
  /// hold nothing, so there is nothing to tell them apart. `other is Empty<T>`
  /// would not be symmetric, because `Empty<Never>` (what a `const` empty
  /// gets inside a generic function) is a subtype of every `Empty<T>`.
  /// [hashCode] is constant, so equal empties have the same hash.
  @override
  bool operator ==(Object other) => other is Empty;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'Optional.empty()';
}
