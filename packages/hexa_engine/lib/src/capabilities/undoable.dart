import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../turn/rejection_reason.dart';

/// A game that can undo moves (Hexa Fit without limit, Hexa Merge one move).
///
/// An optional capability: the session offers it only when its variant
/// allows undo, so nobody has to ask which variant it is (ISP).
abstract interface class IUndoable {
  /// Whether there is a move to undo, for example to enable the button.
  bool canUndo();

  /// Goes back one move, or answers why it cannot (nothing to undo).
  @useResult
  Result<void, RejectionReason> undo();
}
