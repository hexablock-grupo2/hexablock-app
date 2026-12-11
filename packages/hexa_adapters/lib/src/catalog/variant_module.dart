import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../http/leaderboard_submission.dart';
import '../levels/level_source.dart';
import '../presentation/mappers/cell_view_mapper.dart';
import '../presentation/mappers/game_panel_mapper.dart';
import '../presentation/mappers/gesture_to_move_mapper.dart';
import '../presentation/mappers/idle_hint_mapper.dart';
import '../presentation/mappers/turn_animation_mapper.dart';
import '../serializers/state_serializer.dart';
import 'variant_descriptor.dart';

/// Everything that is particular to one variant, in one object, so the
/// composition root registers a variant with one line.
///
/// Each part is a Strategy that the generic code uses without asking which
/// variant it serves.
abstract interface class IVariantModule<
  TCell extends Object,
  TMove extends Object,
  TState extends IGameState<TCell>,
  TPiece extends Object
> {
  VariantDescriptor descriptor();

  /// How a finished game changes the player's progress.
  IProgressModel progressModel();

  /// How a saved game of this variant is written and read.
  IStateSerializer<TState> serializer();

  ICellViewMapper<TCell> cells();

  IGestureToMoveMapper<TMove, TState> gestures();

  IGamePanelMapper<TState> panel();

  /// How a turn of this variant is animated. A variant without animations
  /// answers [NoTurnAnimations].
  ITurnAnimationMapper<TState> animations();

  /// What this variant suggests to an idle player. A variant without a hint
  /// answers [NoIdleHint].
  IIdleHintMapper<TState> hints();

  /// Which results go to this variant's leaderboard.
  ILeaderboardSubmission submission();

  /// The sounds of this variant's events: event name (`GameEvent.name()`)
  /// to sound id. The composition root gives them to the audio event listener
  /// of this variant's games, so a new variant brings its sounds without any
  /// change to the audio code.
  Map<String, String> sounds();

  /// The factory of each game, reading the levels from [levels] when the
  /// variant has them.
  IGameFactoryProvider<TCell, TMove, TState, TPiece> factories(
    ILevelSource levels,
  );
}
