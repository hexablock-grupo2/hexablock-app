import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// Evaluates unlockable theme milestones from saved progress and an optional
/// live score update from an in-progress or just-finished game.
@immutable
final class CheckThemeUnlocks {
  const CheckThemeUnlocks({
    this.gameId = const Optional.empty(),
    this.score = const Optional.empty(),
  });

  final Optional<GameId> gameId;
  final Optional<int> score;
}
