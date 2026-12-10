import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

/// A use case that answers a script: each call takes the next step, and the
/// last step repeats. A step is a [Result] to answer, or an [Object] to
/// throw (an `Exception` or an `Error`).
///
/// It is both a command and a query, so one fake serves both constructors
/// of the decorators.
final class ScriptedCommand<TIn, TOut>
    implements ICommandService<TIn, TOut>, IQueryService<TIn, TOut> {
  ScriptedCommand(this._steps);

  /// Always answers [result].
  ScriptedCommand.answering(Result<TOut, AppError> result) : this([result]);

  /// Always throws [thrown].
  ScriptedCommand.throwing(Object thrown) : this([thrown]);

  final List<Object> _steps;

  /// Every request received, in order.
  final List<TIn> requests = [];

  int get calls => requests.length;

  @override
  Future<Result<TOut, AppError>> execute(TIn request) async {
    final index = requests.length < _steps.length
        ? requests.length
        : _steps.length - 1;
    requests.add(request);
    final step = _steps[index];
    if (step is Result<TOut, AppError>) {
      return step;
    }
    throw step;
  }
}

/// A request with a readable `toString`, for the logs.
final class Ping {
  const Ping(this.id);

  final int id;

  @override
  String toString() => 'Ping#$id';
}
