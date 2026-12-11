import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// The levels of each game. A test makes the server fail with
/// [refreshFailure]; when it works, [levelsFromServer] join the saved ones.
final class StubLevelRepository implements ILevelRepository {
  final Map<GameId, List<LevelRef>> levels = {};
  final Map<GameId, List<LevelRef>> levelsFromServer = {};
  AppError? refreshFailure;
  AppError? levelsFailure;
  int refreshCalls = 0;

  @override
  Future<Result<List<LevelRef>, AppError>> levelsOf(GameId gameId) async {
    if (levelsFailure case final error?) {
      return Failure(error);
    }
    return Success(levels[gameId] ?? const []);
  }

  @override
  Future<Result<void, AppError>> refreshFromRemote(GameId gameId) async {
    refreshCalls++;
    if (refreshFailure case final error?) {
      return Failure(error);
    }
    levels[gameId] = [...?levels[gameId], ...?levelsFromServer[gameId]];
    return const Success(null);
  }
}

/// The progress in the account. [pushed] is what was sent last.
final class StubRemoteProgressGateway implements IRemoteProgressGateway {
  List<PlayerProgress> remote = [];
  List<PlayerProgress> pushed = [];
  AppError? pullFailure;
  AppError? pushFailure;

  @override
  Future<Result<List<PlayerProgress>, AppError>> pull() async {
    if (pullFailure case final error?) {
      return Failure(error);
    }
    return Success(remote);
  }

  @override
  Future<Result<void, AppError>> push(List<PlayerProgress> progress) async {
    if (pushFailure case final error?) {
      return Failure(error);
    }
    pushed = progress;
    return const Success(null);
  }
}

/// Leaderboards: [entries] are answered as they are, [submitted] collects
/// what was sent, and [submitFailureFor] fails the submission of one game.
final class StubLeaderboardGateway implements ILeaderboardGateway {
  List<LeaderboardEntry> entries = [];
  final List<PlayerProgress> submitted = [];
  AppError? topFailure;
  GameId? submitFailureFor;
  AppError submitFailure = const AppError('network-unavailable', 'offline');

  /// The arguments of the last `top` call.
  GameId? lastGame;
  Optional<LevelId> lastLevel = const Optional.empty();
  int? lastLimit;

  @override
  Future<Result<List<LeaderboardEntry>, AppError>> top(
    GameId gameId,
    Optional<LevelId> level,
    int limit,
  ) async {
    lastGame = gameId;
    lastLevel = level;
    lastLimit = limit;
    if (topFailure case final error?) {
      return Failure(error);
    }
    return Success(entries);
  }

  @override
  Future<Result<void, AppError>> submit(PlayerProgress progress) async {
    if (progress.gameId == submitFailureFor) {
      return Failure(submitFailure);
    }
    submitted.add(progress);
    return const Success(null);
  }
}

/// The accounts on the server: [loginFailure] and [registerFailure] make
/// each call fail; [registered] collects the emails that were registered.
final class StubAuthGateway implements IAuthGateway {
  AuthTokens tokens = const AuthTokens(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
  );
  AppError? loginFailure;
  AppError? registerFailure;
  final List<String> registered = [];

  @override
  Future<Result<AuthTokens, AppError>> login(
    String email,
    String password,
  ) async {
    if (loginFailure case final error?) {
      return Failure(error);
    }
    return Success(tokens);
  }

  @override
  Future<Result<void, AppError>> register(
    String email,
    String username,
    String password,
  ) async {
    if (registerFailure case final error?) {
      return Failure(error);
    }
    registered.add(email);
    return const Success(null);
  }
}

/// The tokens kept on the device.
final class InMemoryAuthTokenRepository implements IAuthTokenRepository {
  Optional<AuthTokens> stored = const Optional.empty();
  AppError? storeFailure;
  AppError? clearFailure;

  @override
  Future<bool> isAuthenticated() async => stored.isPresent;

  @override
  Future<Result<void, AppError>> store(AuthTokens tokens) async {
    if (storeFailure case final error?) {
      return Failure(error);
    }
    stored = Optional.of(tokens);
    return const Success(null);
  }

  @override
  Future<Result<void, AppError>> clear() async {
    if (clearFailure case final error?) {
      return Failure(error);
    }
    stored = const Optional.empty();
    return const Success(null);
  }
}

/// The settings kept on the device.
final class InMemorySettingsRepository implements ISettingsRepository {
  UserSettings settings = const UserSettings.defaults();
  AppError? loadFailure;
  AppError? saveFailure;

  @override
  Future<Result<UserSettings, AppError>> load() async {
    if (loadFailure case final error?) {
      return Failure(error);
    }
    return Success(settings);
  }

  @override
  Future<Result<void, AppError>> save(UserSettings settings) async {
    if (saveFailure case final error?) {
      return Failure(error);
    }
    this.settings = settings;
    return const Success(null);
  }
}

/// Remembers what the use cases asked the audio to do.
final class SpyAudioControl implements IAudioControl {
  bool? soundMuted;
  bool? musicMuted;
  int? soundVolume;
  int? musicVolume;
  String? musicTrack;

  @override
  Future<void> setSoundMuted(bool muted) async => soundMuted = muted;

  @override
  Future<void> setMusicMuted(bool muted) async => musicMuted = muted;

  @override
  Future<void> setSoundVolume(int volume) async => soundVolume = volume;

  @override
  Future<void> setMusicVolume(int volume) async => musicVolume = volume;

  @override
  Future<void> chooseMusic(String track) async => musicTrack = track;
}
