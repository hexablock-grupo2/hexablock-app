import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import 'color_stack.dart';
import 'place_stack.dart';
import 'sort_level.dart';
import 'sort_rules.dart';
import 'sort_scoring.dart';
import 'sort_stack_source.dart';
import 'sort_state.dart';

/// Builds the Hexa Sort family for one level (Abstract Factory): the
/// level's board, random stacks in the level's colours, the Sort rules with
/// the level's goals, and the Sort scoring.
final class HexaSortFactory
    extends GameVariantFactory<ColorStack, PlaceStack, SortState, ColorStack> {
  const HexaSortFactory(this._level, {this._scoring = const SortScoring()});

  static const GameId id = GameId('hexa-sort');

  final SortLevel _level;
  final IScoringPolicy<SortState> _scoring;

  @override
  GameId gameId() => id;

  @override
  Optional<LevelId> levelId() => Optional.of(_level.id);

  /// No undo, no redo and no stopwatch (§1.5).
  @override
  VariantCapabilities capabilities() => VariantCapabilities();

  @override
  @protected
  HexagonShape createShape() => HexagonShape(_level.radius);

  @override
  @protected
  SortStackSource createPieceSource(IRandomSource random) =>
      SortStackSource(_level.colors, random);

  @override
  @protected
  SortRules createRules(
    IBoardShape shape,
    IPieceSource<ColorStack> pieces,
    IRandomSource random,
  ) => SortRules(shape: shape, goals: _level.goals, stacks: pieces);

  @override
  @protected
  Optional<IScoringPolicy<SortState>> createScoring() => Optional.of(_scoring);
}
