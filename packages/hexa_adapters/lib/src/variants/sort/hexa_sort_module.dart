import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../catalog/variant_descriptor.dart';
import '../../catalog/variant_module.dart';
import '../../http/leaderboard_submission.dart';
import '../../http/level_score_submission.dart';
import '../../levels/level_game_factory_provider.dart';
import '../../levels/level_source.dart';
import '../../levels/sort_level_reader.dart';
import '../../presentation/mappers/board_view_mapper.dart';
import '../../presentation/mappers/cell_view_mapper.dart';
import '../../presentation/mappers/game_panel_mapper.dart';
import '../../presentation/mappers/gesture_to_move_mapper.dart';
import '../../presentation/mappers/idle_hint_mapper.dart';
import '../../presentation/mappers/turn_animation_mapper.dart';
import '../../serializers/sort_state_serializer.dart';
import '../../serializers/state_serializer.dart';
import '../shared/common_sounds.dart';
import 'sort_cell_view_mapper.dart';
import 'sort_gesture_mapper.dart';
import 'sort_idle_hint.dart';
import 'sort_panel_mapper.dart';
import 'sort_turn_animations.dart';

/// Everything particular to Hexa Sort: a game of levels that ranks by points.
///
/// It brings its own leaderboard rule and game factory, so registering it
/// takes no argument. A rule change (another score rule) is a different
/// `factories`, and a different leaderboard rule is a different
/// `submission`.
final class HexaSortModule
    implements IVariantModule<ColorStack, PlaceStack, SortState, ColorStack> {
  const HexaSortModule({
    this._submission = const LevelScoreSubmission(),
    this._factories = _standardFactories,
  });

  final ILeaderboardSubmission _submission;
  final IGameFactoryProvider<ColorStack, PlaceStack, SortState, ColorStack>
  Function(ILevelSource levels)
  _factories;

  /// The standard game: its levels come from [levels].
  static IGameFactoryProvider<ColorStack, PlaceStack, SortState, ColorStack>
  _standardFactories(ILevelSource levels) => LevelGameFactoryProvider(
    gameId: HexaSortFactory.id,
    source: levels,
    reader: const SortLevelReader(),
    build: HexaSortFactory.new,
  );

  @override
  VariantDescriptor descriptor() => const VariantDescriptor(
    gameId: HexaSortFactory.id,
    hasLevels: true,
    hasUndo: false,
    hasRedo: false,
    timed: false,
    leaderboardUnit: LeaderboardUnit.points,
    maxStars: Optional.empty(),
  );

  @override
  IProgressModel progressModel() => const LevelsProgressModel.withoutStars();

  @override
  IStateSerializer<SortState> serializer() => const SortStateSerializer();

  @override
  ICellViewMapper<ColorStack> cells() => const SortCellViewMapper();

  @override
  IGestureToMoveMapper<PlaceStack, SortState> gestures() =>
      const SortGestureMapper();

  @override
  IGamePanelMapper<SortState> panel() => const SortPanelMapper();

  @override
  ITurnAnimationMapper<SortState> animations() =>
      SortTurnAnimations(BoardViewMapper(cells()));

  @override
  IIdleHintMapper<SortState> hints() => const SortIdleHint();

  @override
  ILeaderboardSubmission submission() => _submission;

  /// Only the shared events: the stack, the chips and the completed ten are
  /// heard through the animation.
  @override
  Map<String, String> sounds() => commonSounds;

  @override
  IGameFactoryProvider<ColorStack, PlaceStack, SortState, ColorStack> factories(
    ILevelSource levels,
  ) => _factories(levels);
}
