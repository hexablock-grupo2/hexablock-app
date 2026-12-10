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
import '../../serializers/fit_state_serializer.dart';
import '../../serializers/state_serializer.dart';
import '../shared/common_sounds.dart';
import 'fit_cell_view_mapper.dart';
import 'fit_gesture_mapper.dart';
import 'fit_panel_mapper.dart';

/// Everything particular to Hexa Fit: a game of levels with undo, redo and a
/// stopwatch, whose leaderboard ranks by stars.
///
/// The leaderboard rule and the way the game's factory is built come from
/// the composition root, so the module does not depend on how the levels or
/// the server are reached.
final class HexaFitModule
    implements IVariantModule<PieceId, FitMove, FitState, FitPiece> {
  const HexaFitModule({required this._submission, required this._factories});

  final ILeaderboardSubmission _submission;
  final IGameFactoryProvider<PieceId, FitMove, FitState, FitPiece> Function(
    ILevelSource levels,
  )
  _factories;

  @override
  VariantDescriptor descriptor() => VariantDescriptor(
    gameId: HexaFitFactory.id,
    hasLevels: true,
    hasUndo: true,
    hasRedo: true,
    timed: true,
    leaderboardUnit: LeaderboardUnit.stars,
    maxStars: Optional.of(FitScoring.starLimits.length),
  );

  @override
  IProgressModel progressModel() => const LevelsProgressModel.withStars();

  @override
  IStateSerializer<FitState> serializer() => const FitStateSerializer();

  @override
  ICellViewMapper<PieceId> cells() => const FitCellViewMapper();

  @override
  IGestureToMoveMapper<FitMove, FitState> gestures() =>
      const FitGestureMapper();

  @override
  IGamePanelMapper<FitState> panel() => const FitPanelMapper();

  @override
  ILeaderboardSubmission submission() => _submission;

  @override
  Map<String, String> sounds() => const {
    ...commonSounds,
    'fit-piece-placed': 'fit-place',
    'fit-piece-removed': 'fit-remove',
  };

  @override
  IGameFactoryProvider<PieceId, FitMove, FitState, FitPiece> factories(
    ILevelSource levels,
  ) => _factories(levels);
}
