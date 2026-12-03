/// Identifies one piece of a Hexa Fit level. It is also what a covered cell
/// holds: the board says which piece covers each cell.
final class PieceId {
  const PieceId(this.value);

  final int value;

  @override
  bool operator ==(Object other) => other is PieceId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'PieceId($value)';
}
