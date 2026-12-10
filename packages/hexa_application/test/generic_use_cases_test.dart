import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import 'support/fake_game_ports.dart';
import 'support/fake_variants.dart';
import 'support/result_reading.dart';

/// Starts a game of any variant and plays [moves], with the same use case
/// classes whatever the cell, move, state and piece types are.
Future<ActiveGameResponse<TState>> playGame<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
>(
  GameVariantFactory<TCell, TMove, TState, TPiece> factory,
  List<TMove> moves,
  InMemoryProgressRepository progress,
) async {
  final clock = FixedClock(DateTime.utc(2026, 12, 10));
  final sessions = InMemoryGameSessionRepository<TCell, TMove, TState>();
  final start = StartGameUseCase<TCell, TMove, TState, TPiece>(
    StubFactoryProvider(factory),
    sessions,
    clock,
  );
  final apply = ApplyMoveUseCase<TCell, TMove, TState>(
    sessions,
    FinishedGameRecorder(sessions, progress, const HighScoreProgressModel()),
    clock,
  );
  var response = valueOf(
    await start.execute(const StartGame(Optional.empty())),
  );
  for (final move in moves) {
    response = valueOf(await apply.execute(ApplyMove(move)));
  }
  return response;
}

void main() {
  group('generic use cases', () {
    test(
      'should_serve_two_different_variants_when_same_use_case_class_is_reused',
      () async {
        // Arrange
        final progress = InMemoryProgressRepository();

        // Act
        final pebbles = await playGame(const PebbleFactory(), const [
          PebbleMove(HexCoord(0, 0)),
          PebbleMove(HexCoord(1, 0)),
          PebbleMove(HexCoord(0, 1)),
        ], progress);
        final drops = await playGame(const DropFactory(), const [
          DropMove(HexCoord(0, 0)),
          DropMove(HexCoord(1, 0)),
        ], progress);

        // Assert
        expect(pebbles.snapshot.outcome, GameOutcome.victory);
        expect(pebbles.snapshot.score, const Score(30));
        expect(drops.snapshot.outcome, GameOutcome.victory);
        expect(drops.snapshot.score, const Score(10));
        expect(
          progress.saved.keys,
          unorderedEquals([PebbleFactory.id, DropFactory.id]),
        );
      },
    );

    test(
      'should_keep_each_variant_progress_apart_when_both_are_played',
      () async {
        // Arrange
        final progress = InMemoryProgressRepository();

        // Act
        await playGame(const DropFactory(), const [
          DropMove(HexCoord(0, 0)),
          DropMove(HexCoord(1, 0)),
        ], progress);

        // Assert
        expect(
          progress.saved[DropFactory.id]!.bestScore,
          const Optional.of(Score(10)),
        );
        expect(progress.saved.containsKey(PebbleFactory.id), isFalse);
      },
    );
  });
}
