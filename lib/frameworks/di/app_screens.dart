import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../l10n/supported_locales.dart';
import '../navigation/app_dependencies.dart';
import '../platform/music_tracks.dart';
import '../theme/hexa_themes.dart';
import 'app_use_cases.dart';

/// Gives each screen its view model.
AppDependencies composeScreens({
  required VariantCatalog catalog,
  required AppUseCases useCases,
  required bool online,
  required void Function(String sound) playSound,
  required void Function(GameId game) prepareSounds,
}) => AppDependencies(
  catalog: catalog,
  online: online,
  playSound: playSound,
  prepareSounds: prepareSounds,
  home: HomeViewModel(
    catalog: catalog,
    syncProgress: useCases.syncProgress,
    syncLeaderboard: useCases.syncLeaderboard,
  ),
  settings: SettingsViewModel(
    getSettings: useCases.getSettings,
    changeLanguage: useCases.changeLanguage,
    setSoundMuted: useCases.setSoundMuted,
    setMusicMuted: useCases.setMusicMuted,
    setSoundVolume: useCases.setSoundVolume,
    setMusicVolume: useCases.setMusicVolume,
    chooseMusic: useCases.chooseMusic,
    chooseTheme: useCases.chooseTheme,
    resetProgress: useCases.resetProgress,
    supportedLanguages: [
      for (final locale in appSupportedLocales) locale.languageCode,
    ],
    musicTracks: [for (final track in MusicTracks.all) track.id],
    themes: [for (final theme in hexaThemes) theme.id],
    getAvailableThemes: Optional.of(useCases.getAvailableThemes),
  ),
  login: LoginViewModel(
    login: useCases.login,
    register: useCases.register,
    syncProgress: useCases.syncProgress,
    logout: useCases.logout,
    getAuthStatus: useCases.getAuthStatus,
  ),
  leaderboard: LeaderboardViewModel(
    leaderboard: useCases.getLeaderboard,
    levels: useCases.getLevels,
    catalog: catalog,
  ),
  levels: LevelSelectViewModel(levels: useCases.getLevels, catalog: catalog),
  createResult: (game, result) => ResultViewModel(
    game: game,
    result: result,
    levels: useCases.getLevels,
    publish: online
        ? Optional.of(useCases.syncLeaderboard)
        : const Optional.empty(),
  ),
  checkThemeUnlocks: useCases.checkThemeUnlocks.execute,
);
