import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/recording_logger.dart';

/// A use case that asks the server for the progress and counts its asks.
final class _AskingUseCase
    implements ICommandService<int, List<PlayerProgress>> {
  _AskingUseCase(this._server);

  final IRemoteProgressGateway _server;
  int asks = 0;

  @override
  Future<Result<List<PlayerProgress>, AppError>> execute(int command) {
    asks++;
    return _server.pull();
  }
}

void main() {
  const server = OfflineServer();
  final lines = PlayerProgress.empty(const GameId('hexa-lines'));

  group('OfflineServer', () {
    test('should_answer_offline_without_retry_when_no_server', () async {
      // Arrange
      final inner = _AskingUseCase(server);
      final decorated = ErrorHandlingDecorator.command(
        inner,
        logger: RecordingLogger(),
        networkRetries: 3,
        retryDelay: Duration.zero,
      );

      // Act
      final result = await decorated.execute(1);

      // Assert
      expect(errorOf(result), AdapterErrors.offline);
      expect(inner.asks, 1);
    });

    test('should_answer_offline_when_logging_in', () async {
      // Arrange
      const IAuthGateway auth = server;

      // Act
      final result = await auth.login('ana@example.com', 'a-long-password');

      // Assert
      expect(errorOf(result), AdapterErrors.offline);
    });

    test('should_answer_offline_when_registering', () async {
      // Arrange
      const IAuthGateway auth = server;

      // Act
      final result = await auth.register('ana@example.com', 'ana', 'secret-1');

      // Assert
      expect(errorOf(result), AdapterErrors.offline);
    });

    test('should_answer_offline_when_pulling_progress', () async {
      // Arrange
      const IRemoteProgressGateway progress = server;

      // Act
      final result = await progress.pull();

      // Assert
      expect(errorOf(result), AdapterErrors.offline);
    });

    test('should_answer_offline_when_pushing_progress', () async {
      // Arrange
      const IRemoteProgressGateway progress = server;

      // Act
      final result = await progress.push([lines]);

      // Assert
      expect(errorOf(result), AdapterErrors.offline);
    });

    test('should_answer_offline_when_reading_a_leaderboard', () async {
      // Arrange
      const ILeaderboardGateway leaderboard = server;

      // Act
      final result = await leaderboard.top(
        const GameId('hexa-lines'),
        const Optional.empty(),
        10,
      );

      // Assert
      expect(errorOf(result), AdapterErrors.offline);
    });

    test('should_answer_offline_when_submitting_results', () async {
      // Arrange
      const ILeaderboardGateway leaderboard = server;

      // Act
      final result = await leaderboard.submit(lines);

      // Assert
      expect(errorOf(result), AdapterErrors.offline);
    });

    test('should_use_a_code_that_is_not_the_network_failure_when_offline', () {
      // Arrange
      const offline = AdapterErrors.offline;

      // Act
      final isRetried = offline == AdapterErrors.networkUnavailable;

      // Assert
      expect(offline.code, 'offline');
      expect(isRetried, isFalse);
    });
  });
}
