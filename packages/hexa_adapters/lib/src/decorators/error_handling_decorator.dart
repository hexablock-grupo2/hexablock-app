import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

import '../shared/adapter_errors.dart';

/// Aspect: handles the failures of the outside world in one place, so no use
/// case knows the mechanism.
///
/// - **Unexpected exceptions.** An [Exception] thrown by an adapter (a
///   plugin, for example) becomes [AdapterErrors.unexpected] and is logged:
///   the screen shows a message instead of the app stopping. An [Error] is a
///   programming error and is not caught.
/// - **Network retries.** When the answer is [AdapterErrors.networkUnavailable],
///   the request is sent again up to `networkRetries` times, after
///   `retryDelay`. Only for use cases that are safe to repeat: syncing,
///   reading a leaderboard and logging in, never registering (if the first
///   request arrived, a second one would fail with "email already used").
///
/// Like the backend's, one class serves both ports: use
/// [ErrorHandlingDecorator.command] or [ErrorHandlingDecorator.query].
final class ErrorHandlingDecorator<TIn, TOut>
    implements ICommandService<TIn, TOut>, IQueryService<TIn, TOut> {
  /// Handles the failures of the command use case [inner].
  ///
  /// Throws [ArgumentError] when [networkRetries] is negative.
  ErrorHandlingDecorator.command(
    ICommandService<TIn, TOut> inner, {
    required ILogger logger,
    int networkRetries = 0,
    Duration retryDelay = defaultRetryDelay,
  }) : this._(inner.execute, logger, networkRetries, retryDelay);

  /// Handles the failures of the query use case [inner].
  ///
  /// Throws [ArgumentError] when [networkRetries] is negative.
  ErrorHandlingDecorator.query(
    IQueryService<TIn, TOut> inner, {
    required ILogger logger,
    int networkRetries = 0,
    Duration retryDelay = defaultRetryDelay,
  }) : this._(inner.execute, logger, networkRetries, retryDelay);

  ErrorHandlingDecorator._(
    this._inner,
    this._logger,
    this._networkRetries,
    this._retryDelay,
  ) {
    if (_networkRetries < 0) {
      throw ArgumentError.value(
        _networkRetries,
        'networkRetries',
        'must not be negative',
      );
    }
  }

  /// How long to wait before sending a request again: enough for a phone to
  /// change from Wi-Fi to mobile data, and short enough for a player who is
  /// waiting for a screen.
  static const Duration defaultRetryDelay = Duration(seconds: 2);

  final Future<Result<TOut, AppError>> Function(TIn request) _inner;
  final ILogger _logger;
  final int _networkRetries;
  final Duration _retryDelay;

  @override
  Future<Result<TOut, AppError>> execute(TIn request) async {
    var retriesLeft = _networkRetries;
    while (true) {
      final result = await _attempt(request);
      final networkFailure = switch (result) {
        Failure(error: AdapterErrors.networkUnavailable) => true,
        _ => false,
      };
      if (retriesLeft == 0 || !networkFailure) {
        return result;
      }
      retriesLeft--;
      _logger.info('$_name could not reach the server, trying again');
      await Future<void>.delayed(_retryDelay);
    }
  }

  Future<Result<TOut, AppError>> _attempt(TIn request) async {
    try {
      return await _inner(request);
    } on Exception catch (exception) {
      // Only the type: the message of a library may carry user data.
      _logger.error(
        '$_name threw ${exception.runtimeType}',
        AdapterErrors.unexpected,
      );
      return Failure<TOut, AppError>(AdapterErrors.unexpected);
    }
  }

  /// The name of the command or query, such as `SyncProgress`.
  String get _name => '$TIn';
}
