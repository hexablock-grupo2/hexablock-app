import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:http/http.dart' as http;

import 'app_storage.dart';

/// Makes the gateways to the server (Abstract Factory). One family talks to the
/// API and the other one works without a server, so nothing else in the app
/// asks whether it is online.
abstract interface class IServerGateways {
  /// Whether there is a server, to offer the account and the leaderboard.
  bool get isOnline;

  IAuthGateway auth();

  IRemoteProgressGateway progressOf(ProgressOwner owner);

  /// [submissions] says what each game sends.
  ILeaderboardGateway leaderboardOf(
    ProgressOwner owner,
    Map<GameId, ILeaderboardSubmission> submissions,
  );

  /// The levels of the server, which go on top of the bundled ones.
  List<ILevelSource> levels();

  void dispose();
}

/// The gateways to the API at `baseUrl`.
final class HttpServerGateways implements IServerGateways {
  HttpServerGateways({
    required Uri baseUrl,
    required this._client,
    required this._storage,
  }) : _api = HexaApiClient(
         client: _client,
         baseUrl: baseUrl,
         tokens: _storage.tokens,
       );

  final http.Client _client;
  final AppStorage _storage;
  final HexaApiClient _api;

  @override
  bool get isOnline => true;

  @override
  IAuthGateway auth() => HttpAuthGateway(_api);

  @override
  IRemoteProgressGateway progressOf(ProgressOwner owner) =>
      HttpProgressGateway(_api, owner: owner);

  @override
  ILeaderboardGateway leaderboardOf(
    ProgressOwner owner,
    Map<GameId, ILeaderboardSubmission> submissions,
  ) => HttpLeaderboardGateway(
    api: _api,
    owner: owner,
    submissions: submissions,
    store: _storage.device,
  );

  @override
  List<ILevelSource> levels() => [
    CachedRemoteLevelSource(api: _api, cache: _storage.device),
  ];

  @override
  void dispose() => _client.close();
}

/// The gateways of an app that has no server.
final class OfflineServerGateways implements IServerGateways {
  const OfflineServerGateways();

  static const OfflineServer _server = OfflineServer();

  @override
  bool get isOnline => false;

  @override
  IAuthGateway auth() => _server;

  @override
  IRemoteProgressGateway progressOf(ProgressOwner owner) => _server;

  @override
  ILeaderboardGateway leaderboardOf(
    ProgressOwner owner,
    Map<GameId, ILeaderboardSubmission> submissions,
  ) => _server;

  @override
  List<ILevelSource> levels() => const [];

  @override
  void dispose() {}
}
