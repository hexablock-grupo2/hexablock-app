import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/fit_fixture.dart';
import '../support/support.dart';

/// Checking a move must answer what playing it would, in every variant. A
/// fifth variant adds one call to [main].
void main() {
  runCheckTests(
    name: 'Hexa Lines',
    factory: () => HexaLinesFactory(),
    movesOf: (state) => [
      for (var index = 0; index < state.tray.length; index++)
        for (final cell in _around(state.board())) PlacePiece(index, cell),
    ],
    outOfRange: const [
      PlacePiece(-1, HexCoord.origin),
      PlacePiece(99, HexCoord.origin),
      PlacePiece(0, HexCoord(50, 50)),
    ],
  );

  runCheckTests(
    name: 'Hexa Merge',
    factory: () => const HexaMergeFactory(),
    movesOf: (_) => [
      for (final direction in HexDirection.values) Slide(direction),
    ],
    // Every direction is a move: there is nothing out of range.
    outOfRange: const [],
  );

  runCheckTests(
    name: 'Hexa Sort',
    factory: () {
      final level = SortLevelBuilder(const LevelId('hexa-sort-9'))
          .withGoals(2)
          .withColors(const [TileColor.red, TileColor.blue, TileColor.green])
          .build();
      return switch (level) {
        Success(:final value) => HexaSortFactory(value),
        Failure(:final error) => fail('Invalid level: ${error.message}'),
      };
    },
    movesOf: (state) => [
      for (final cell in _around(state.board())) PlaceStack(cell),
    ],
    outOfRange: const [PlaceStack(HexCoord(50, 50))],
  );

  runCheckTests(
    name: 'Hexa Fit',
    factory: () => HexaFitFactory(fitLevel()),
    movesOf: (state) => [
      for (final piece in state.pieces) ...[
        for (final cell in _around(state.board()))
          PlaceFitPiece(piece.id, cell),
        RemoveFitPiece(piece.id),
        for (final direction in RotationDirection.values)
          RotateFitPiece(piece.id, direction),
      ],
    ],
    outOfRange: const [
      PlaceFitPiece(PieceId(99), HexCoord.origin),
      PlaceFitPiece(triple, HexCoord(50, 50)),
      RemoveFitPiece(PieceId(99)),
    ],
  );
}

/// The cells of [board] and the ones just outside it, in a fixed order.
Set<HexCoord> _around<T extends Object>(HexBoard<T> board) {
  final around = <HexCoord>{};
  final walk = board.cells();
  for (var next = walk.next(); next is Present<HexCoord>; next = walk.next()) {
    around.add(next.value);
    for (final direction in HexDirection.values) {
      around.add(next.value.neighbor(direction));
    }
  }
  return around;
}

/// Why a move was refused, or `accepted`.
String _answerOf<T>(Result<T, RejectionReason> result) => switch (result) {
  Success() => 'accepted',
  Failure(:final error) => error.code,
};

void
runCheckTests<C extends Object, M, S extends IGameState<C>, P extends Object>({
  required String name,
  required GameVariantFactory<C, M, S, P> Function() factory,
  required List<M> Function(S state) movesOf,
  required List<M> outOfRange,
}) {
  const seed = 2026;

  group('$name move check', () {
    test('should_agree_with_play_when_any_move_is_checked', () {
      // Arrange: a seeded game, up to 12 moves
      final built = factory();
      final random = FixedSeedRandom(seed);
      final game = built.createSession(seed, gameStart);
      final checked = <String>[];
      final played = <String>[];

      // Act: every move is checked in the game, and played in a copy of it
      for (
        var turn = 0;
        turn < 12 && game.current().outcome == GameOutcome.inProgress;
        turn++
      ) {
        final allowed = <M>[];
        for (final move in movesOf(game.current().state)) {
          final check = game.check(move);
          checked.add(_answerOf(check));
          final copy = built.restoreSession(
            game.seedToContinue(),
            game.current(),
            Duration.zero,
          );
          resumeAt(copy, gameStart);
          played.add(_answerOf(copy.play(move, gameStart)));
          if (check.isSuccess) {
            allowed.add(move);
          }
        }
        playOn(game, allowed[random.nextInt(allowed.length)], gameStart);
      }

      // Assert
      expect(checked, played);
      expect(checked, contains('accepted'));
      expect(checked.toSet(), hasLength(greaterThan(1)));
    });

    if (outOfRange.isNotEmpty) {
      test('should_refuse_when_the_move_is_out_of_range', () {
        // Arrange
        final session = factory().createSession(seed, gameStart);

        // Act
        final answers = [
          for (final move in outOfRange) session.check(move).isSuccess,
        ];

        // Assert
        expect(answers, everyElement(isFalse));
      });
    }
  });
}
