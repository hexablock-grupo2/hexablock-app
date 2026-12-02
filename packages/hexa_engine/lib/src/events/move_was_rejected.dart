import '../turn/rejection_reason.dart';
import 'game_event.dart';

/// The rules rejected a move. Shared by every variant.
final class MoveWasRejected extends GameEvent {
  const MoveWasRejected(this.reason);

  final RejectionReason reason;

  @override
  String name() => 'move-rejected';
}
