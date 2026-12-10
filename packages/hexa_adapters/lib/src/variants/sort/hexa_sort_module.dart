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
import '../../serializers/sort_state_serializer.dart';
import '../../serializers/state_serializer.dart';
import '../shared/common_sounds.dart';
import 'sort_cell_view_mapper.dart';
import 'sort_gesture_mapper.dart';
import 'sort_panel_mapper.dart';

/// Everything particular to Hexa Sort: a game of levels that ranks by points.
///
/// The leaderboard rule and the way the game's factory is built come from
/// the composition root, so the module does not depend on how the levels or
/// the server are reached.
final class HexaSortModule
    implements IVariantModule<ColorStack, PlaceStack, SortState, ColorStack> {
  const HexaSortModule({required this._submission, required this._factories});

  final ILeaderboardSubmission _submission;
  final IGameFactoryProvider<ColorStack, PlaceStack, SortState, ColorStack>
  Function(ILevelSource levels)
  _factories;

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
  ILeaderboardSubmission submission() => _submission;

  @override
  Map<String, String> sounds() => const {
    ...commonSounds,
    'stack-placed': 'place',
    'stack-merged': 'stack-merge',
    'stack-completed': 'complete',
  };

  @override
  IGameFactoryProvider<ColorStack, PlaceStack, SortState, ColorStack> factories(
    ILevelSource levels,
  ) => _factories(levels);
}
