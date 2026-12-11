import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/animated_turns.dart';
import '../support/variant_fixtures.dart';

/// What the tests check in every game, whatever its types are.
final class _Game {
  const _Game({
    required this.name,
    required this.mustSee,
    required this.sounds,
    required this.heardAtOnce,
    required this.turns,
  });

  final String name;

  /// What must happen in the turns, or the test would prove nothing.
  final Set<String> mustSee;

  /// The sound ids its animations may play.
  final Set<String> sounds;

  /// The events the listener voices on their own: the rows of the module's
  /// `sounds()` and of the listener's default table.
  final Set<String> heardAtOnce;

  final List<AnimatedTurn> Function() turns;
}

/// Events that make no sound on purpose: the joins of a slide are heard, not
/// the slide, and the screen sounds the end of the game.
const _silentOnPurpose = {'tiles-slid', 'game-over'};

_Game _gameOf<
  TCell extends Object,
  TMove extends Object,
  TState extends IGameState<TCell>,
  TPiece extends Object
>(
  VariantFixture<TCell, TMove, TState, TPiece> fixture,
  IVariantModule<TCell, TMove, TState, TPiece> module, {
  required Set<String> mustSee,
}) {
  final animations = module.animations();
  return _Game(
    name: fixture.name,
    mustSee: mustSee,
    sounds: animations.sounds(),
    heardAtOnce: {
      ...module.sounds().keys,
      ...AudioEventListener.defaultSounds.keys,
    },
    turns: () =>
        animatedTurns(fixture, cells: module.cells(), animations: animations),
  );
}

List<_Game> _games() => [
  _gameOf(
    linesFixture(),
    const HexaLinesModule(),
    mustSee: {'piece-placed', 'line-cleared'},
  ),
  _gameOf(
    mergeFixture(),
    const HexaMergeModule(),
    mustSee: {'tiles-slid', 'tile-merged', 'tile-spawned'},
  ),
  _gameOf(
    sortFixture(),
    const HexaSortModule(),
    mustSee: {'stack-placed', 'stack-merged', 'stack-completed'},
  ),
  _gameOf(
    fitFixture(),
    const HexaFitModule(),
    mustSee: {'fit-piece-placed', 'fit-piece-removed', 'fit-piece-turned'},
  ),
];

/// Draws again, at once, every cell that changed.
final class _Jump<TCell extends Object, TState extends IGameState<TCell>>
    implements ITurnAnimationMapper<TState> {
  _Jump(this._board);

  final BoardViewMapper<TCell> _board;

  @override
  TurnAnimation toAnimation(
    TState before,
    List<GameEvent> events,
    TState after,
  ) => TurnAnimation(
    length: Duration.zero,
    looks: [
      for (final at in cellsOf(before.board()))
        LookChange(at: Duration.zero, look: _board.cellAt(after.board(), at)),
    ],
  );

  @override
  Set<String> sounds() => const {};
}

AnimatedTurn _turnShownAs(TurnAnimation animation) => (
  before: BoardView.empty,
  events: const [],
  animation: animation,
  after: BoardView.empty,
);

void main() {
  for (final game in _games()) {
    group(game.name, () {
      test('should_see_everything_when_two_hundred_turns_are_played', () {
        // Arrange
        final turns = game.turns();

        // Act
        final seen = eventNamesOf(turns);

        // Assert
        expect(turns, hasLength(200));
        expect(seen, containsAll(game.mustSee));
      });

      test('should_end_on_the_real_board_when_every_step_is_applied', () {
        // Arrange
        final turns = game.turns();

        // Act
        final problems = problemsIn(turns, sounds: game.sounds);

        // Assert
        expect(problems, isEmpty);
      });

      // An event is voiced in one place: the listener's table, or a cue of
      // the animation of its turn.
      test('should_play_a_cue_when_a_turn_has_an_event_the_table_lacks', () {
        // Arrange
        final turns = game.turns();

        // Act
        final silent = [
          for (final (index, turn) in turns.indexed)
            if (turn.animation.cues.isEmpty)
              for (final event in turn.events)
                if (!game.heardAtOnce.contains(event.name()) &&
                    !_silentOnPurpose.contains(event.name()))
                  'turn $index: ${event.name()}',
        ];

        // Assert
        expect(silent, isEmpty);
      });

      test('should_not_voice_an_event_twice_when_its_turn_has_cues', () {
        // Arrange
        final turns = game.turns();

        // Act
        final twice = {
          for (final turn in turns)
            if (turn.animation.cues.isNotEmpty)
              for (final event in turn.events)
                if (game.heardAtOnce.contains(event.name())) event.name(),
        };

        // Assert
        expect(twice, isEmpty);
      });
    });
  }

  // The check itself: it must accept a right animation and refuse a wrong
  // one, or the test above proves nothing.
  group('the check of the animations', () {
    test('should_find_nothing_when_the_animation_ends_on_the_real_board', () {
      // Arrange
      const module = HexaSortModule();
      final turns = animatedTurns(
        sortFixture(),
        cells: module.cells(),
        animations: _Jump<ColorStack, SortState>(
          BoardViewMapper(module.cells()),
        ),
      );

      // Act
      final problems = problemsIn(turns, sounds: const {});

      // Assert
      expect(problems, isEmpty);
    });

    test('should_find_every_turn_when_the_animation_changes_no_cell', () {
      // Arrange: every turn of Hexa Sort changes the board
      final turns = animatedTurns(
        sortFixture(),
        cells: const HexaSortModule().cells(),
        animations: const NoTurnAnimations<SortState>(),
      );

      // Act
      final problems = problemsIn(turns, sounds: const {});

      // Assert
      expect(problems, hasLength(turns.length));
      expect(problems, everyElement(contains('real board')));
    });

    test('should_find_the_step_when_it_ends_after_the_animation', () {
      // Arrange
      const animation = TurnAnimation(
        length: Duration(milliseconds: 100),
        effects: [
          CellEffect(
            q: 0,
            r: 0,
            motion: CellMotion.drop,
            start: Duration(milliseconds: 50),
            length: Duration(milliseconds: 51),
          ),
        ],
      );

      // Act
      final problems = problemsIn([_turnShownAs(animation)], sounds: const {});

      // Assert
      expect(problems.single, contains('after the animation'));
    });

    test('should_find_the_sound_when_the_mapper_does_not_list_it', () {
      // Arrange
      const animation = TurnAnimation(
        length: Duration.zero,
        cues: [SoundCue(at: Duration.zero, sound: 'meow')],
      );

      // Act
      final problems = problemsIn(
        [_turnShownAs(animation)],
        sounds: const {'place'},
      );

      // Assert
      expect(problems.single, contains('meow'));
    });

    test('should_find_the_cell_when_its_looks_are_out_of_order', () {
      // Arrange
      const look = CellView(q: 0, r: 0);
      const board = BoardView([look]);
      const animation = TurnAnimation(
        length: Duration(milliseconds: 100),
        looks: [
          LookChange(at: Duration(milliseconds: 100), look: look),
          LookChange(at: Duration.zero, look: look),
        ],
      );

      // Act
      final problems = problemsIn([
        (before: board, events: const [], animation: animation, after: board),
      ], sounds: const {});

      // Assert
      expect(problems.single, contains('out of order'));
    });
  });
}
