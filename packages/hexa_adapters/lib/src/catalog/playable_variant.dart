import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../presentation/game/game_use_cases.dart';
import '../presentation/game/game_view_model.dart';
import '../presentation/game/game_view_model_contract.dart';
import '../presentation/mappers/board_view_mapper.dart';
import '../presentation/mappers/cell_view_mapper.dart';
import '../presentation/mappers/game_panel_mapper.dart';
import '../presentation/mappers/gesture_to_move_mapper.dart';
import '../presentation/mappers/idle_hint_mapper.dart';
import '../presentation/mappers/turn_animation_mapper.dart';
import 'playable_variant_contract.dart';
import 'variant_descriptor.dart';

/// The one implementation of [IPlayableVariant]: it holds the parts of a
/// variant and builds a [GameViewModel] from them (Factory Method).
///
/// Bounded generics: the same bounds as [GameViewModel], which it builds.
final class PlayableVariant<
  TCell extends Object,
  TMove extends Object,
  TState extends IGameState<TCell>
>
    implements IPlayableVariant {
  PlayableVariant({
    required this._descriptor,
    required this._useCases,
    required this._cells,
    required this._gestures,
    required this._panel,
    required this._animations,
    required this._hints,
    required this._clock,
  });

  final VariantDescriptor _descriptor;
  final GameUseCases<TMove, TState> _useCases;
  final ICellViewMapper<TCell> _cells;
  final IGestureToMoveMapper<TMove, TState> _gestures;
  final IGamePanelMapper<TState> _panel;
  final ITurnAnimationMapper<TState> _animations;
  final IIdleHintMapper<TState> _hints;
  final IClock _clock;

  @override
  VariantDescriptor descriptor() => _descriptor;

  @override
  Future<Result<bool, AppError>> hasSavedGame() async {
    switch (await _useCases.getActive.execute(const GetActiveGame())) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: Present()):
        return const Success(true);
      case Success(value: Empty()):
        return const Success(false);
    }
  }

  @override
  IGameViewModel createGameViewModel() => GameViewModel<TCell, TMove, TState>(
    variant: _descriptor,
    useCases: _useCases,
    board: BoardViewMapper<TCell>(_cells),
    gestures: _gestures,
    panel: _panel,
    animations: _animations,
    hints: _hints,
    clock: _clock,
  );
}
