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
import '../../serializers/lines_state_serializer.dart';
import '../../serializers/state_serializer.dart';
import '../shared/common_sounds.dart';
import 'lines_cell_view_mapper.dart';
import 'lines_gesture_mapper.dart';
import 'lines_idle_hint.dart';
import 'lines_panel_mapper.dart';
import 'lines_turn_animations.dart';

/// Everything particular to Hexa Lines: an endless game that ranks by points.
///
/// It brings its own leaderboard rule and game factory, so registering it
/// takes no argument. A rule change (a bigger board, another score rule) is
/// a different `factories`, and a different leaderboard rule is a different
/// `submission`.
final class HexaLinesModule
    implements IVariantModule<TileColor, PlacePiece, LinesState, ColoredPiece> {
  const HexaLinesModule({
    this._submission = const EndlessScoreSubmission(),
    this._factories = _standardFactories,
  });

  final ILeaderboardSubmission _submission;
  final IGameFactoryProvider<TileColor, PlacePiece, LinesState, ColoredPiece>
  Function(ILevelSource levels)
  _factories;

  /// The standard game: no levels, so the source is not used.
  static IGameFactoryProvider<TileColor, PlacePiece, LinesState, ColoredPiece>
  _standardFactories(ILevelSource _) =>
      EndlessGameFactoryProvider(HexaLinesFactory());

  @override
  VariantDescriptor descriptor() => const VariantDescriptor(
    gameId: HexaLinesFactory.id,
    hasLevels: false,
    hasUndo: false,
    hasRedo: false,
    timed: false,
    leaderboardUnit: LeaderboardUnit.points,
    maxStars: Optional.empty(),
  );

  @override
  IProgressModel progressModel() => const HighScoreProgressModel();

  @override
  IStateSerializer<LinesState> serializer() => const LinesStateSerializer();

  @override
  ICellViewMapper<TileColor> cells() => const LinesCellViewMapper();

  @override
  IGestureToMoveMapper<PlacePiece, LinesState> gestures() =>
      const LinesGestureMapper();

  @override
  IGamePanelMapper<LinesState> panel() => const LinesPanelMapper();

  @override
  ITurnAnimationMapper<LinesState> animations() =>
      LinesTurnAnimations(BoardViewMapper(cells()));

  @override
  IIdleHintMapper<LinesState> hints() => const LinesIdleHint();

  @override
  ILeaderboardSubmission submission() => _submission;

  /// Only the shared events: the piece and the cleared lines are heard
  /// through the animation.
  @override
  Map<String, String> sounds() => commonSounds;

  @override
  IGameFactoryProvider<TileColor, PlacePiece, LinesState, ColoredPiece>
  factories(ILevelSource levels) => _factories(levels);
}
