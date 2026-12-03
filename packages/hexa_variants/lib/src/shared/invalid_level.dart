/// Why a level could not be built from its data, for example a level file
/// with no goals. Shared by the variants with levels (Hexa Sort, Hexa Fit).
///
/// The [message] is for developers and logs; the screen shows its own text.
final class InvalidLevel {
  const InvalidLevel(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      other is InvalidLevel && other.message == message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'InvalidLevel($message)';
}
