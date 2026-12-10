import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// Command: delete the progress of one game on this device, so the player
/// starts it again from zero. The progress of the other games is not touched.
@immutable
final class ResetProgress {
  const ResetProgress(this.gameId);

  final GameId gameId;

  @override
  bool operator ==(Object other) =>
      other is ResetProgress && other.gameId == gameId;

  @override
  int get hashCode => gameId.hashCode;

  @override
  String toString() => 'ResetProgress(${gameId.value})';
}
