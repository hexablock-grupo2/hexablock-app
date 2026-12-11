import 'package:material_ui/material_ui.dart';

import '../../adapters/presentation/auth/login_view_model.dart';
import '../../adapters/presentation/home/playable_variant.dart';
import '../../adapters/presentation/leaderboard/leaderboard_view_model.dart';
import '../../adapters/presentation/levels/level_select_view_model.dart';
import '../../adapters/presentation/result/game_result_view.dart';
import '../../adapters/presentation/result/result_view_model.dart';
import '../app/app_dependencies.dart';
import '../l10n/generated/app_localizations.dart';
import '../presentation/auth/login_screen.dart';
import '../presentation/game/game_screen.dart';
import '../presentation/leaderboard/leaderboard_screen.dart';
import '../presentation/levels/level_select_screen.dart';
import '../presentation/result/result_screen.dart';
import '../presentation/settings/settings_screen.dart';

/// Moves between screens (statement §3.6: home, game selection, level
/// selection, game, victory, defeat). Navigator 1.0 with page routes, so no
/// routing package is needed. Screens only receive callbacks; this class is
/// the only one that knows which screen comes next.
class AppNavigator {
  AppNavigator(
    this._deps, {
    this.onLanguageChanged,
    this.onThemeChanged,
  });

  final AppDependencies _deps;

  /// Lets the app root switch the language live after it is saved.
  final void Function(String? code)? onLanguageChanged;

  /// Lets the app root switch the theme mode live after it is saved.
  final void Function(bool isDark)? onThemeChanged;

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  NavigatorState get _navigator => navigatorKey.currentState!;

  /// Level-based games open the level selection first; endless games start.
  void openVariant(IPlayableVariant variant) {
    _push(variant.hasLevels() ? _levelSelect(variant) : _game(variant, null));
  }

  void openSettings() => _push(
    SettingsScreen(
      viewModel: _deps.settings,
      onLanguageChanged: onLanguageChanged,
      onThemeChanged: onThemeChanged,
    ),
  );

  void openLeaderboard() => _push(
    LeaderboardScreen(
      games: _deps.catalog.all(),
      viewModel: LeaderboardViewModel(
        levelCatalog: _deps.levels,
        gateway: _deps.leaderboard,
      ),
    ),
  );

  void openAccount() => _push(
    LoginScreen(
      viewModel: LoginViewModel(gateway: _deps.auth),
      onAuthenticated: (username) {
        _navigator.pop();
        final context = navigatorKey.currentContext!;
        messengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).authWelcome(username)),
          ),
        );
      },
    ),
  );

  Widget _levelSelect(IPlayableVariant variant) => LevelSelectScreen(
    title: variant.title(),
    gameId: variant.gameId(),
    viewModel: LevelSelectViewModel(catalog: _deps.levels),
    onOpenLevel: (levelId) => _push(_game(variant, levelId)),
  );

  Widget _game(IPlayableVariant variant, String? levelId) => GameScreen(
    title: variant.title(),
    hint: _deps.variantHints[variant.gameId()],
    viewModel: variant.createGameViewModel(),
    levelId: levelId,
    onFinished: (result) => _replace(_result(variant, result)),
    onExit: () => _navigator.pop(),
  );

  Widget _result(IPlayableVariant variant, GameResultView result) =>
      ResultScreen(
        title: variant.title(),
        viewModel: ResultViewModel(result),
        onAction: (action) => _replace(
          _game(
            variant,
            action == ResultAction.nextLevel
                ? result.nextLevelId
                : result.levelId,
          ),
        ),
        onHome: () => _navigator.popUntil((route) => route.isFirst),
      );

  void _push(Widget screen) =>
      _navigator.push(MaterialPageRoute<void>(builder: (_) => screen));

  void _replace(Widget screen) => _navigator.pushReplacement(
    MaterialPageRoute<void>(builder: (_) => screen),
  );
}