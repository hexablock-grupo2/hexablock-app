import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../catalog/variant_descriptor.dart';
import '../../catalog/variant_module.dart';
import '../../http/leaderboard_submission.dart';
import '../../levels/level_source.dart';
import '../../presentation/mappers/cell_view_mapper.dart';
import '../../presentation/mappers/game_panel_mapper.dart';
import '../../presentation/mappers/gesture_to_move_mapper.dart';
import '../../serializers/merge_state_serializer.dart';
import '../../serializers/state_serializer.dart';
import '../shared/common_sounds.dart';
import 'merge_cell_view_mapper.dart';
import 'merge_gesture_mapper.dart';
import 'merge_panel_mapper.dart';

/// Everything particular to Hexa Merge: an endless game with one undo that
/// ranks by points.
///
/// The leaderboard rule and the way the game's factory is built come from
/// the composition root, so the module does not depend on how the levels or
/// the server are reached.
final class HexaMergeModule
    implements IVariantModule<NumberTile, Slide, MergeState, NumberTile> {
  const HexaMergeModule({required this._submission, required this._factories});

  final ILeaderboardSubmission _submission;
  final IGameFactoryProvider<NumberTile, Slide, MergeState, NumberTile>
  Function(ILevelSource levels)
  _factories;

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
  ILeaderboardSubmission submission() => _submission;

  @override
  Map<String, String> sounds() => const {
    ...commonSounds,
    'tile-merged': 'merge',
    'tile-spawned': 'spawn',
  };

  @override
  IGameFactoryProvider<NumberTile, Slide, MergeState, NumberTile> factories(
    ILevelSource levels,
  ) => _factories(levels);
}
