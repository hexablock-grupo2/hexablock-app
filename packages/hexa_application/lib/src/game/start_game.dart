import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// Command: start a new game, replacing the saved one if there is any.
@immutable
final class StartGame {
  const StartGame(this.level);

  /// The level to play, or empty for the endless game.
  final Optional<LevelId> level;
}
