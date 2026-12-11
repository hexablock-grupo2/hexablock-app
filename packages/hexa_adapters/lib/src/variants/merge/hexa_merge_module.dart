import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../catalog/variant_descriptor.dart';
import '../../catalog/variant_module.dart';
import '../../http/endless_score_submission.dart';
import '../../http/leaderboard_submission.dart';
import '../../levels/endless_game_factory_provider.dart';
import '../../levels/level_source.dart';
import '../../presentation/mappers/board_view_mapper.dart';
import '../../presentation/mappers/cell_view_mapper.dart';
import '../../presentation/mappers/game_panel_mapper.dart';
import '../../presentation/mappers/gesture_to_move_mapper.dart';
import '../../presentation/mappers/idle_hint_mapper.dart';
import '../../presentation/mappers/turn_animation_mapper.dart';
import '../../serializers/merge_state_serializer.dart';
import '../../serializers/state_serializer.dart';
import '../shared/common_sounds.dart';
import 'merge_cell_view_mapper.dart';
import 'merge_gesture_mapper.dart';
import 'merge_idle_hint.dart';
import 'merge_panel_mapper.dart';
import 'merge_turn_animations.dart';

/// Everything particular to Hexa Merge: an endless game with one undo that
/// ranks by points.
///
/// It brings its own leaderboard rule and game factory, so registering it
/// takes no argument. A rule change (a bigger board, another score rule) is
/// a different `factories`, and a different leaderboard rule is a different
/// `submission`.
final class HexaMergeModule
    implements IVariantModule<NumberTile, Slide, MergeState, NumberTile> {
  const HexaMergeModule({
    this._submission = const EndlessScoreSubmission(),
    this._factories = _standardFactories,
  });

  final ILeaderboardSubmission _submission;
  final IGameFactoryProvider<NumberTile, Slide, MergeState, NumberTile>
  Function(ILevelSource levels)
  _factories;

  /// The standard game: no levels, so the source is not used.
  static IGameFactoryProvider<NumberTile, Slide, MergeState, NumberTile>
  _standardFactories(ILevelSource _) =>
      const EndlessGameFactoryProvider(HexaMergeFactory());

  @override
  VariantDescriptor descriptor() => const VariantDescriptor(
    gameId: HexaMergeFactory.id,
    hasLevels: false,
    hasUndo: true,
    hasRedo: false,
    timed: false,
    leaderboardUnit: LeaderboardUnit.points,
    maxStars: Optional.empty(),
  );

  @override
  IProgressModel progressModel() => const HighScoreProgressModel();

  @override
  IStateSerializer<MergeState> serializer() => const MergeStateSerializer();

  @override
  ICellViewMapper<NumberTile> cells() => const MergeCellViewMapper();

  @override
  IGestureToMoveMapper<Slide, MergeState> gestures() =>
      const MergeGestureMapper();

  @override
  IGamePanelMapper<MergeState> panel() => const MergePanelMapper();

  @override
  ITurnAnimationMapper<MergeState> animations() =>
      MergeTurnAnimations(BoardViewMapper(cells()));

  @override
  IIdleHintMapper<MergeState> hints() => const MergeIdleHint();

  @override
  ILeaderboardSubmission submission() => _submission;

  /// Only the shared events: the joins and the new tile are heard through the
  /// animation.
  @override
  Map<String, String> sounds() => commonSounds;

  @override
  IGameFactoryProvider<NumberTile, Slide, MergeState, NumberTile> factories(
    ILevelSource levels,
  ) => _factories(levels);
}
