import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'app_storage.dart';
import 'server_gateways.dart';

/// The use cases that belong to no game: account, sync, leaderboard, levels
/// and settings. Every one is wrapped by the aspects (logging and errors).
///
/// Only what is safe to repeat is sent again when the network fails: logging
/// in, syncing and reading a leaderboard. Registering is not.
final class AppUseCases {
  AppUseCases({
    required this._storage,
    required this._server,
    required this._levels,
    required this._audio,
    required this._submissions,
    required this._aspects,
    this._themes = const [],
    this._themeRules = const [],
  });

  /// How many times a use case that is safe to repeat is sent again.
  static const int _networkRetries = 1;

  /// A level opens when the one before it is completed. It is the same in every
  /// game with levels, and the stars do not count.
  static const ILevelUnlockPolicy _unlockRule =
      LevelsProgressModel.withoutStars();

  final AppStorage _storage;
  final IServerGateways _server;
  final ILevelSource _levels;
  final IAudioControl _audio;
  final Map<GameId, ILeaderboardSubmission> _submissions;
  final UseCaseAspects _aspects;
  final List<String> _themes;
  final List<ThemeUnlockRule> _themeRules;

  late final ICommandService<Login, void> login = _aspects.command(
    LoginUseCase(_server.auth(), _storage.session),
    networkRetries: _networkRetries,
  );

  late final ICommandService<RegisterUser, void> register = _aspects.command(
    RegisterUserUseCase(_server.auth()),
  );

  /// Only the device is asked and changed, so it works without a network.
  late final ICommandService<Logout, void> logout = _aspects.command(
    LogoutUseCase(_storage.session),
  );

  late final IQueryService<GetAuthStatus, bool> getAuthStatus = _aspects.query(
    GetAuthStatusUseCase(_storage.session),
  );

  late final ICommandService<SyncProgress, void> syncProgress = _aspects
      .command(
        PerOwnerCommand(
          _storage.owners,
          (owner) => SyncProgressUseCase(
            _storage.progressOf(owner),
            _server.progressOf(owner),
          ),
        ),
        networkRetries: _networkRetries,
      );

  /// One for the whole app: two of them would send the same result twice.
  late final ICommandService<SyncLeaderboard, void> syncLeaderboard = _aspects
      .command(
        PerOwnerCommand(
          _storage.owners,
          (owner) => SyncLeaderboardUseCase(
            _storage.progressOf(owner),
            _server.leaderboardOf(owner, _submissions),
          ),
        ),
        networkRetries: _networkRetries,
      );

  /// Reading a leaderboard is public, so it is the same for every owner. The
  /// log gets no player name.
  late final IQueryService<GetLeaderboard, List<LeaderboardEntry>>
  getLeaderboard = _aspects.query(
    GetLeaderboardUseCase(
      _server.leaderboardOf(const ProgressOwner.guest(), _submissions),
    ),
    networkRetries: _networkRetries,
    describeResponse: Optional.of((entries) => '${entries.length} entries'),
  );

  late final IQueryService<GetLevelSelection, List<LevelSlot>> getLevels =
      _aspects.query(
        GetLevelSelectionUseCase(
          LevelRepository(_levels),
          _storage.progress,
          _unlockRule,
        ),
        describeResponse: Optional.of((slots) => '${slots.length} levels'),
      );

  late final IQueryService<GetUserSettings, UserSettings> getSettings = _aspects
      .query(GetUserSettingsUseCase(_storage.settings));

  late final ICommandService<ChangeLanguage, void> changeLanguage = _aspects
      .command(ChangeLanguageUseCase(_storage.settings));

  late final ICommandService<SetSoundMuted, void> setSoundMuted = _aspects
      .command(SetSoundMutedUseCase(_storage.settings, _audio));

  late final ICommandService<SetMusicMuted, void> setMusicMuted = _aspects
      .command(SetMusicMutedUseCase(_storage.settings, _audio));

  late final ICommandService<SetSoundVolume, void> setSoundVolume = _aspects
      .command(SetSoundVolumeUseCase(_storage.settings, _audio));

  late final ICommandService<SetMusicVolume, void> setMusicVolume = _aspects
      .command(SetMusicVolumeUseCase(_storage.settings, _audio));

  late final ICommandService<ChooseMusic, void> chooseMusic = _aspects.command(
    ChooseMusicUseCase(_storage.settings, _audio),
  );

  late final ICommandService<ChooseTheme, void> chooseTheme = _aspects.command(
    ChooseThemeUseCase(_storage.settings),
  );

  late final IQueryService<GetAvailableThemes, List<ThemeAvailability>>
  getAvailableThemes = _aspects.query(
    GetAvailableThemesUseCase(
      progress: _storage.progress,
      unlocks: _storage.themeUnlocks,
      themes: _themes,
      rules: _themeRules,
    ),
    describeResponse: Optional.of((themes) => '${themes.length} themes'),
  );

  late final ICommandService<CheckThemeUnlocks, List<String>>
  checkThemeUnlocks = _aspects.command(
    CheckThemeUnlocksUseCase(
      progress: _storage.progress,
      unlocks: _storage.themeUnlocks,
      themes: _themes,
      rules: _themeRules,
    ),
    describeResponse: Optional.of((unlocked) => '${unlocked.length} new'),
  );

  late final ICommandService<ResetProgress, void> resetProgress = _aspects
      .command(ResetProgressUseCase(_storage.progress));
}
