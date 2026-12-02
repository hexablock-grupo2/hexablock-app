import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../turn/rejection_reason.dart';

/// A game that can redo undone moves (only Hexa Fit). An optional
/// capability, like `IUndoable`.
abstract interface class IRedoable {
  /// Whether there is an undone move to play again.
  bool canRedo();

  /// Plays again the last undone move, or answers why it cannot (nothing to
  /// redo).
  @useResult
  Result<void, RejectionReason> redo();
}
