import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

import 'error_handling_decorator.dart';
import 'logging_decorator.dart';

/// The one place that wraps a use case with the aspects of the client, so the
/// composition root does not wire decorators by hand.
///
/// The order is fixed: **Logging → ErrorHandling → use case**. Logging is the
/// outer one, so the log shows the final result, after any retry, and also a
/// failure that error handling made out of an exception.
///
/// A use case is retried after a network failure only when the caller asks
/// for it with `networkRetries`. It is `0` by default, so a use case that is
/// not safe to repeat (registering, for example) is never sent twice.
final class UseCaseAspects {
  const UseCaseAspects(
    this._logger,
    this._clock, {
    this._retryDelay = ErrorHandlingDecorator.defaultRetryDelay,
  });

  final ILogger _logger;
  final IClock _clock;
  final Duration _retryDelay;

  /// Wraps the command use case [inner]. [describeRequest] and
  /// [describeResponse] change how the log writes what came in and out.
  ///
  /// Throws [ArgumentError] when [networkRetries] is negative.
  ICommandService<TIn, TOut> command<TIn, TOut>(
    ICommandService<TIn, TOut> inner, {
    int networkRetries = 0,
    Optional<String Function(TIn request)> describeRequest =
        const Optional.empty(),
    Optional<String Function(TOut response)> describeResponse =
        const Optional.empty(),
  }) => LoggingDecorator.command(
    ErrorHandlingDecorator.command(
      inner,
      logger: _logger,
      networkRetries: networkRetries,
      retryDelay: _retryDelay,
    ),
    logger: _logger,
    clock: _clock,
    describeRequest: describeRequest,
    describeResponse: describeResponse,
  );

  /// Wraps the query use case [inner]. [describeRequest] and
  /// [describeResponse] change how the log writes what came in and out.
  ///
  /// Throws [ArgumentError] when [networkRetries] is negative.
  IQueryService<TIn, TOut> query<TIn, TOut>(
    IQueryService<TIn, TOut> inner, {
    int networkRetries = 0,
    Optional<String Function(TIn request)> describeRequest =
        const Optional.empty(),
    Optional<String Function(TOut response)> describeResponse =
        const Optional.empty(),
  }) => LoggingDecorator.query(
    ErrorHandlingDecorator.query(
      inner,
      logger: _logger,
      networkRetries: networkRetries,
      retryDelay: _retryDelay,
    ),
    logger: _logger,
    clock: _clock,
    describeRequest: describeRequest,
    describeResponse: describeResponse,
  );
}
