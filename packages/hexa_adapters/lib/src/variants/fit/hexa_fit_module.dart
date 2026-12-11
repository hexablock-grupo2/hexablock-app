import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../catalog/variant_descriptor.dart';
import '../../catalog/variant_module.dart';
import '../../http/leaderboard_submission.dart';
import '../../http/level_stars_submission.dart';
import '../../levels/fit_level_reader.dart';
import '../../levels/level_game_factory_provider.dart';
import '../../levels/level_source.dart';
import '../../presentation/mappers/board_view_mapper.dart';
import '../../presentation/mappers/cell_view_mapper.dart';
import '../../presentation/mappers/game_panel_mapper.dart';
import '../../presentation/mappers/gesture_to_move_mapper.dart';
import '../../presentation/mappers/idle_hint_mapper.dart';
import '../../presentation/mappers/turn_animation_mapper.dart';
import '../../serializers/fit_state_serializer.dart';
import '../../serializers/state_serializer.dart';
import '../shared/common_sounds.dart';
import 'fit_cell_view_mapper.dart';
import 'fit_gesture_mapper.dart';
import 'fit_idle_hint.dart';
import 'fit_panel_mapper.dart';
import 'fit_turn_animations.dart';

/// Everything particular to Hexa Fit: a game of levels with undo, redo and a
/// stopwatch, whose leaderboard ranks by stars.
///
/// It brings its own leaderboard rule and game factory, so registering it
/// takes no argument. A rule change is a different `factories`, and a
/// different leaderboard rule is a different `submission`.
final class HexaFitModule
    implements IVariantModule<PieceId, FitMove, FitState, FitPiece> {
  const HexaFitModule({
    this._submission = const LevelStarsSubmission(),
    this._factories = _standardFactories,
  });

  final ILeaderboardSubmission _submission;
  final IGameFactoryProvider<PieceId, FitMove, FitState, FitPiece> Function(
    ILevelSource levels,
  )
  _factories;

  /// The standard game: its levels come from [levels].
  static IGameFactoryProvider<PieceId, FitMove, FitState, FitPiece>
  _standardFactories(ILevelSource levels) => LevelGameFactoryProvider(
    gameId: HexaFitFactory.id,
    source: levels,
    reader: const FitLevelReader(),
    build: HexaFitFactory.new,
  );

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
  ITurnAnimationMapper<FitState> animations() =>
      FitTurnAnimations(BoardViewMapper(cells()));

  @override
  IIdleHintMapper<FitState> hints() => const FitIdleHint();

  @override
  ILeaderboardSubmission submission() => _submission;

  /// Only the shared events: placing, taking off and turning a piece are
  /// heard through the animation.
  @override
  Map<String, String> sounds() => commonSounds;

  @override
  IGameFactoryProvider<PieceId, FitMove, FitState, FitPiece> factories(
    ILevelSource levels,
  ) => _factories(levels);
}
