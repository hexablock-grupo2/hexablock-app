import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:http/testing.dart';

import 'expect_unreadable.dart';
import 'fake_api.dart';
import 'in_memory_key_value_store.dart';

/// The app on one device, with the real use cases and adapters, wired as the
/// composition root wires them. [FakePhone.restarted] is the same device
/// after the app was closed.
final class FakePhone {
  FakePhone(FakeApi server)
    : this._(server, InMemoryKeyValueStore(), InMemorySecureKeyValueStore());

  FakePhone._(this._server, this.device, this.secrets);

  final FakeApi _server;
  final InMemoryKeyValueStore device;
  final InMemorySecureKeyValueStore secrets;

  late final ProgressOwners owners = ProgressOwners(device);
  late final SecureAuthTokenRepository _tokens = SecureAuthTokenRepository(
    secrets,
  );
  late final OwnerAuthTokenRepository session = OwnerAuthTokenRepository(
    _tokens,
    owners,
  );
  late final HexaApiClient _api = HexaApiClient(
    client: MockClient(_server.respond),
    baseUrl: Uri.parse('https://api.example.test'),
    tokens: _tokens,
  );

  /// The progress as the screens see it.
  late final LocalProgressRepository progress = LocalProgressRepository(
    OwnedKeyValueStore.ofCurrent(device, owners),
  );

  late final ICommandService<Login, void> login = LoginUseCase(
    HttpAuthGateway(_api),
    session,
  );
  late final ICommandService<ResetProgress, void> reset = ResetProgressUseCase(
    progress,
  );
  late final ICommandService<SyncProgress, void> syncProgress = PerOwnerCommand(
    owners,
    (owner) => SyncProgressUseCase(
      _progressOf(owner),
      HttpProgressGateway(_api, owner: owner),
    ),
  );
  late final ICommandService<SyncLeaderboard, void> syncLeaderboard =
      PerOwnerCommand(
        owners,
        (owner) => SyncLeaderboardUseCase(
          _progressOf(owner),
          HttpLeaderboardGateway(
            api: _api,
            owner: owner,
            submissions: {
              linesGame: const EndlessScoreSubmission(),
              mergeGame: const EndlessScoreSubmission(),
            },
            store: device,
          ),
        ),
      );

  LocalProgressRepository _progressOf(ProgressOwner owner) =>
      LocalProgressRepository(OwnedKeyValueStore.of(device, owner));

  FakePhone restarted() => FakePhone._(_server, device, secrets);

  Future<Result<void, AppError>> tryLogIn(String player) =>
      login.execute(Login(email: '$player@example.com', password: 'secret-1'));

  Future<void> logIn(String player) => mustSucceed(tryLogIn(player));

  Future<void> logOut() => mustSucceed(session.clear());

  /// Finishes a game with [points].
  Future<void> play(GameId game, int points) async {
    final before = valueOf(await progress.load(game));
    final after = const HighScoreProgressModel().record(
      before,
      GameResult(
        gameId: game,
        levelId: const Optional.empty(),
        outcome: GameOutcome.defeat,
        score: Score(points),
        stars: const Optional.empty(),
      ),
    );
    await mustSucceed(progress.save(after));
  }

  Future<Result<void, AppError>> trySync() =>
      syncProgress.execute(const SyncProgress());

  /// Sends the progress and the results.
  Future<void> sync() async {
    await mustSucceed(trySync());
    await mustSucceed(syncLeaderboard.execute(const SyncLeaderboard()));
  }

  /// The best scores on the screen, by game.
  Future<Map<GameId, int>> scores() async => {
    for (final game in valueOf(await progress.loadAll()))
      if (game.bestScore case Present(value: final best))
        game.gameId: best.points,
  };
}
