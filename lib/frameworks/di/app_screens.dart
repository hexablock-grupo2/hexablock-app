import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';

import '../l10n/supported_locales.dart';
import '../navigation/app_dependencies.dart';
import 'app_use_cases.dart';

/// Gives each screen its view model.
AppDependencies composeScreens({
  required VariantCatalog catalog,
  required AppUseCases useCases,
  required bool online,
}) => AppDependencies(
  catalog: catalog,
  online: online,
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
    resetProgress: useCases.resetProgress,
    supportedLanguages: [
      for (final locale in appSupportedLocales) locale.languageCode,
    ],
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
);
