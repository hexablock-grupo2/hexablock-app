import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../turn/game_snapshot.dart';
import 'move_record.dart';
import 'undo_policy.dart';

/// The moves that can be undone and redone (Memento): it keeps snapshots, so
/// undoing a move is going back to the snapshot before it.
///
/// Mutable, and owned by one game session.
final class MoveHistory<TMove, TState> {
  MoveHistory(this._policy);

  final UndoPolicy _policy;
  final List<MoveRecord<TMove, TState>> _done = [];
  final List<MoveRecord<TMove, TState>> _undone = [];

  /// Remembers a played move. Undone moves can no longer be redone, and the
  /// oldest moves are forgotten when the policy allows fewer.
  void record(MoveRecord<TMove, TState> record) {
    _done.add(record);
    _undone.clear();
    while (_done.isNotEmpty && !_policy.canKeep(_done.length)) {
      _done.removeAt(0);
    }
  }

  bool canUndo() => _done.isNotEmpty;

  bool canRedo() => _undone.isNotEmpty;

  /// The snapshot before the last move, or empty when there is nothing to
  /// undo.
  @useResult
  Optional<GameSnapshot<TState>> undo() {
    if (_done.isEmpty) {
      return const Optional.empty();
    }
    final record = _done.removeLast();
    _undone.add(record);
    return Optional.of(record.before);
  }

  /// The snapshot after the last undone move, or empty when there is nothing
  /// to redo.
  @useResult
  Optional<GameSnapshot<TState>> redo() {
    if (_undone.isEmpty) {
      return const Optional.empty();
    }
    final record = _undone.removeLast();
    _done.add(record);
    return Optional.of(record.after);
  }
}
