import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import 'app_error.dart';

/// Input port of every use case that changes something: a [TCommand] in, a
/// [TResponse] or an [AppError] out (Command).
///
/// Every command use case implements this one interface, so a single
/// decorator adds logging, error handling or authentication to all of them
/// (AOP without libraries). Most commands answer `void`. The game commands
/// answer with the game as it is after the command, because a move can end
/// the game and the finished game is no longer saved: the screen could not
/// ask for it afterwards.
abstract interface class ICommandService<TCommand, TResponse> {
  /// Runs [command]. A failure the player can meet (no network, a rejected
  /// move) comes back as a [Failure]; it never throws for it.
  @useResult
  Future<Result<TResponse, AppError>> execute(TCommand command);
}
