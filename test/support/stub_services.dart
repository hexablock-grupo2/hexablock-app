import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

/// A command service that answers what the test says and remembers what it was
/// asked.
class StubCommand<TCommand, TResponse>
    implements ICommandService<TCommand, TResponse> {
  StubCommand(this.handler);

  /// Always answers with [value].
  StubCommand.success(TResponse value)
    : handler = ((_) async => Success(value));

  /// Always fails with [error].
  StubCommand.failure(AppError error) : handler = ((_) async => Failure(error));

  Future<Result<TResponse, AppError>> Function(TCommand command) handler;

  final List<TCommand> calls = [];

  @override
  Future<Result<TResponse, AppError>> execute(TCommand command) {
    calls.add(command);
    return handler(command);
  }
}

/// A query service that answers what the test says and remembers what it was
/// asked.
class StubQuery<TQuery, TResult> implements IQueryService<TQuery, TResult> {
  StubQuery(this.handler);

  /// Always answers with [value].
  StubQuery.success(TResult value) : handler = ((_) async => Success(value));

  /// Always fails with [error].
  StubQuery.failure(AppError error) : handler = ((_) async => Failure(error));

  Future<Result<TResult, AppError>> Function(TQuery query) handler;

  final List<TQuery> calls = [];

  @override
  Future<Result<TResult, AppError>> execute(TQuery query) {
    calls.add(query);
    return handler(query);
  }
}
