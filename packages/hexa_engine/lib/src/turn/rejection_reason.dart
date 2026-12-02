/// Why a move or an action was rejected, as a neutral code (for example
/// `nothing-moved` or `game-paused`). The screen turns the code into text.
final class RejectionReason {
  const RejectionReason(this.code);

  final String code;

  @override
  bool operator ==(Object other) =>
      other is RejectionReason && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'RejectionReason($code)';
}
