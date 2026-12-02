import 'package:hexa_common/hexa_common.dart';

import 'undo_policy.dart';

/// The optional capabilities a variant's sessions offer: undo (and with
/// which policy), redo and a stopwatch.
///
/// The session reads it once, so nobody has to ask which variant it is.
final class VariantCapabilities {
  /// Throws [ArgumentError] when [redo] is on without [undo]: only undone
  /// moves can be redone.
  VariantCapabilities({
    this.undo = const Optional.empty(),
    this.redo = false,
    this.timed = false,
  }) {
    if (redo && !undo.isPresent) {
      throw ArgumentError.value(redo, 'redo', 'needs undo');
    }
  }

  /// How many moves can be undone, or empty when the variant has no undo.
  final Optional<UndoPolicy> undo;
  final bool redo;
  final bool timed;
}
