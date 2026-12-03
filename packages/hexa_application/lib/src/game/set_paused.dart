import 'package:meta/meta.dart';

/// Command: pause the active game, or resume it.
@immutable
final class SetPaused {
  const SetPaused(this.paused);

  /// `true` to pause, `false` to resume.
  final bool paused;
}
