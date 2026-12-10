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
import '../../serializers/lines_state_serializer.dart';
import '../../serializers/state_serializer.dart';
import '../shared/common_sounds.dart';
import 'lines_cell_view_mapper.dart';
import 'lines_gesture_mapper.dart';
import 'lines_panel_mapper.dart';

/// Everything particular to Hexa Lines: an endless game that ranks by points.
///
/// The leaderboard rule and the way the game's factory is built come from
/// the composition root, so the module does not depend on how the levels or
/// the server are reached.
final class HexaLinesModule
    implements IVariantModule<TileColor, PlacePiece, LinesState, ColoredPiece> {
  const HexaLinesModule({required this._submission, required this._factories});

  final ILeaderboardSubmission _submission;
  final IGameFactoryProvider<TileColor, PlacePiece, LinesState, ColoredPiece>
  Function(ILevelSource levels)
  _factories;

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
  ILeaderboardSubmission submission() => _submission;

  @override
  Map<String, String> sounds() => const {
    ...commonSounds,
    'piece-placed': 'place',
    'line-cleared': 'clear',
  };

  @override
  IGameFactoryProvider<TileColor, PlacePiece, LinesState, ColoredPiece>
  factories(ILevelSource levels) => _factories(levels);
}
