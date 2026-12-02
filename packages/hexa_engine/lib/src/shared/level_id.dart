/// Identifies a level of a variant that has levels (Hexa Fit, Hexa Sort).
final class LevelId {
  const LevelId(this.value);

  final String value;

  @override
  bool operator ==(Object other) => other is LevelId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'LevelId($value)';
}
