import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../capabilities/random_source.dart';
import '../geometry/board_shape.dart';
import '../reusable/seeded_random_source.dart';
import '../session/game_engine.dart';
import '../session/game_session.dart';
import '../session/variant_capabilities.dart';
import '../shared/game_id.dart';
import '../shared/level_id.dart';
import '../turn/game_snapshot.dart';
import 'game_rules.dart';
import 'game_state.dart';
import 'piece_source.dart';
import 'scoring_policy.dart';
import 'star_rating.dart';

/// Builds a matching family of objects for one variant (Abstract Factory):
/// shape, piece source, rules, scoring and star rating, so the rules of one
/// variant are never mixed with the scoring of another.
///
/// Randomness is the same for every variant: each session gets its own
/// seeded generator, which its rules and piece source share and whose seed
/// "continue game" saves.
///
/// Each variant extends it and implements the `create…` steps. The order in
/// which the family is assembled into a session is fixed here, once.
/// The steps are `@protected`; a variant's factory repeats the annotation on
/// each step it overrides.
abstract class GameVariantFactory<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
> {
  const GameVariantFactory();

  /// A new game, with randomness from [seed], that starts at [startedAt].
  GameSession<TCell, TMove, TState> createSession(
    int seed,
    DateTime startedAt,
  ) {
    final random = SeededRandomSource(seed);
    return GameSession.start(
      gameId: gameId(),
      levelId: levelId(),
      engine: _createEngine(random),
      random: random,
      capabilities: capabilities(),
      starRating: createStarRating(),
      startedAt: startedAt,
    );
  }

  /// A saved game, continued from [snapshot] after [played] of play. It
  /// starts paused.
  ///
  /// [seed] is the session's `seedToContinue()` saved with the game, so the
  /// random numbers go on exactly where they were.
  GameSession<TCell, TMove, TState> restoreSession(
    int seed,
    GameSnapshot<TState> snapshot,
    Duration played,
  ) {
    final random = SeededRandomSource(seed);
    return GameSession.restore(
      gameId: gameId(),
      levelId: levelId(),
      engine: _createEngine(random),
      random: random,
      capabilities: capabilities(),
      starRating: createStarRating(),
      snapshot: snapshot,
      played: played,
    );
  }

  /// Which variant this factory builds.
  GameId gameId();

  /// The level being played, or empty for the endless variants.
  Optional<LevelId> levelId();

  /// Undo, redo and stopwatch of this variant's sessions.
  VariantCapabilities capabilities();

  @protected
  IBoardShape createShape();

  @protected
  IPieceSource<TPiece> createPieceSource(IRandomSource random);

  @protected
  IGameRules<TCell, TMove, TState> createRules(
    IBoardShape shape,
    IPieceSource<TPiece> pieces,
    IRandomSource random,
  );

  /// How the variant scores each turn, or empty when it gives no points.
  /// Like the stars, points are optional: "no points" is not "zero
  /// points".
  @protected
  Optional<IScoringPolicy<TState>> createScoring();

  /// How the variant awards stars, or empty when it does not.
  @protected
  Optional<IStarRating<TState>> createStarRating() => const Optional.empty();

  /// Fresh rules and piece source for every session, so no game shares
  /// hidden state with another. Rules and piece source share [random], the
  /// session's own generator.
  GameEngine<TCell, TMove, TState> _createEngine(IRandomSource random) =>
      GameEngine(
        createRules(createShape(), createPieceSource(random), random),
        createScoring(),
      );
}
