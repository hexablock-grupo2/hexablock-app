import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/adapter_errors.dart';

/// The server of an app that has none (Null Object): every request is
/// answered at once with [AdapterErrors.offline], so the screens never wait
/// and the game stays fully playable.
///
/// It stands in for the three gateways, so the composition root chooses it
/// instead of the HTTP gateways and no use case knows the difference.
final class OfflineServer
    implements IAuthGateway, IRemoteProgressGateway, ILeaderboardGateway {
  const OfflineServer();

  @override
  Future<Result<AuthTokens, AppError>> login(
    String email,
    String password,
  ) async => const Failure(AdapterErrors.offline);

  @override
  Future<Result<void, AppError>> register(
    String email,
    String username,
    String password,
  ) async => const Failure(AdapterErrors.offline);

  @override
  Future<Result<List<PlayerProgress>, AppError>> pull() async =>
      const Failure(AdapterErrors.offline);

  @override
  Future<Result<void, AppError>> push(List<PlayerProgress> progress) async =>
      const Failure(AdapterErrors.offline);

  @override
  Future<Result<List<LeaderboardEntry>, AppError>> top(
    GameId gameId,
    Optional<LevelId> level,
    int limit,
  ) async => const Failure(AdapterErrors.offline);

  @override
  Future<Result<void, AppError>> submit(PlayerProgress progress) async =>
      const Failure(AdapterErrors.offline);
}
