import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// The seven use cases that play one variant's game, already wrapped by the
/// aspects, handed to its game view model as one value.
@immutable
final class GameUseCases<TMove, TState> {
  const GameUseCases({
    required this.start,
    required this.applyMove,
    required this.undo,
    required this.redo,
    required this.setPaused,
    required this.getActive,
    required this.checkMoves,
  });

  final ICommandService<StartGame, ActiveGameResponse<TState>> start;
  final ICommandService<ApplyMove<TMove>, ActiveGameResponse<TState>> applyMove;
  final ICommandService<UndoMove, ActiveGameResponse<TState>> undo;
  final ICommandService<RedoMove, ActiveGameResponse<TState>> redo;
  final ICommandService<SetPaused, ActiveGameResponse<TState>> setPaused;
  final IQueryService<GetActiveGame, Optional<ActiveGameResponse<TState>>>
  getActive;
  final IQueryService<CheckMoves<TMove>, List<bool>> checkMoves;
}
