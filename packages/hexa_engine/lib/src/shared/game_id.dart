/// Identifies a variant (for example `hexa-merge`).
///
/// An open class instead of an enum, so a fifth variant adds a new id
/// without editing this file.
final class GameId {
  const GameId(this.value);

  final String value;

  @override
  bool operator ==(Object other) => other is GameId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'GameId($value)';
}
