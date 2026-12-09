import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

/// Aspect: logs every use case it wraps, with what came in, what came out
/// and how long it took, without a single call to the logger inside the use
/// cases.
///
/// It wraps the generic input ports, so the same class logs the 16 use cases
/// of the four variants. Like the backend's, one class serves both ports:
/// use [LoggingDecorator.command] or [LoggingDecorator.query].
///
/// The duration also covers performance: the time of `ApplyMove` includes
/// the cascade of Hexa Sort or the search of Hexa Lines.
///
/// A request or response is written with its `toString`, unless a
/// `describe…` function is given (for example, to write the board after a
/// move). Commands that carry a password or a token do not override
/// `toString`, so they never reach the log.
final class LoggingDecorator<TIn, TOut>
    implements ICommandService<TIn, TOut>, IQueryService<TIn, TOut> {
  /// Logs the command use case [inner].
  LoggingDecorator.command(
    ICommandService<TIn, TOut> inner, {
    required ILogger logger,
    required IClock clock,
    Optional<String Function(TIn request)> describeRequest =
        const Optional.empty(),
    Optional<String Function(TOut response)> describeResponse =
        const Optional.empty(),
  }) : this._(inner.execute, logger, clock, describeRequest, describeResponse);

  /// Logs the query use case [inner].
  LoggingDecorator.query(
    IQueryService<TIn, TOut> inner, {
    required ILogger logger,
    required IClock clock,
    Optional<String Function(TIn request)> describeRequest =
        const Optional.empty(),
    Optional<String Function(TOut response)> describeResponse =
        const Optional.empty(),
  }) : this._(inner.execute, logger, clock, describeRequest, describeResponse);

  LoggingDecorator._(
    this._inner,
    this._logger,
    this._clock,
    this._describeRequest,
    this._describeResponse,
  );

  final Future<Result<TOut, AppError>> Function(TIn request) _inner;
  final ILogger _logger;
  final IClock _clock;
  final Optional<String Function(TIn request)> _describeRequest;
  final Optional<String Function(TOut response)> _describeResponse;

  @override
  Future<Result<TOut, AppError>> execute(TIn request) async {
    final started = _clock.now();
    final input = switch (_describeRequest) {
      Present(value: final describe) => describe(request),
      Empty() => '$request',
    };
    _logger.info('$_name started: $input');
    final result = await _inner(request);
    final took = _clock.now().difference(started).inMilliseconds;
    switch (result) {
      case Success(:final value):
        final output = switch (_describeResponse) {
          Present(value: final describe) => describe(value),
          Empty() => '$value',
        };
        _logger.info('$_name succeeded in $took ms: $output');
      case Failure(:final error):
        _logger.error('$_name failed in $took ms', error);
    }
    return result;
  }

  /// The name of the command or query, such as `ApplyMove<MergeMove>`.
  String get _name => '$TIn';
}
