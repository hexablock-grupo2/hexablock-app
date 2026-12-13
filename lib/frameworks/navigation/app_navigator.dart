import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../presentation/game/game_launch.dart';
import '../presentation/game/game_screen.dart';
import '../presentation/home/home_screen.dart';
import '../presentation/leaderboard/leaderboard_screen.dart';
import '../presentation/levels/level_select_screen.dart';
import '../presentation/login/login_screen.dart';
import '../presentation/result/result_screen.dart';
import '../presentation/settings/settings_screen.dart';
import '../presentation/widgets/alert_layer.dart';
import '../theme/hexa_themes.dart';
import 'app_dependencies.dart';

/// Moves between the screens: what each button opens, the question before a
/// new game replaces a saved one, and the way from a game to its result.
class AppNavigator {
  AppNavigator({
    required this.dependencies,
    required this.navigatorKey,
    required this.alertKey,
    this.startsAtHome = true,
  });

  /// Route name given to [HomeScreen] when pushed from the welcome screen.
  static const String homeRoute = '/home';

  final AppDependencies dependencies;
  final GlobalKey<NavigatorState> navigatorKey;

  /// The layer that shows the alert cards above every screen.
  final GlobalKey<AlertLayerState> alertKey;

  /// Whether [HomeScreen] is already the root route instead of sitting above
  /// the welcome screen.
  final bool startsAtHome;

  /// Refreshes the home cards whenever the player comes back to the home
  /// screen, so a new save or a new star shows at once.
  late final _RouteWatcher _watcher = _RouteWatcher(
    isHome: _isHomeRoute,
    onHome: () => dependencies.home.open(),
  );

  NavigatorObserver get observer => _watcher;

  /// Tells the screens that are shown again (the level selection after a
  /// game) to read their data once more.
  final RouteObserver<ModalRoute<void>> routes =
      RouteObserver<ModalRoute<void>>();

  /// True while the saved game is being looked up, so a second tap on a card
  /// does not open a second game.
  bool _starting = false;
  (GameId, int)? _pendingUnlockCheck;
  bool _checkingUnlocks = false;

  NavigatorState get _navigator => navigatorKey.currentState!;

  bool _isHomeRoute(Route<dynamic>? route) => startsAtHome
      ? (route?.isFirst ?? false)
      : route?.settings.name == homeRoute;

  /// Whether the home screen is the one the player sees and can use.
  bool get _homeIsCurrent => startsAtHome
      ? (_watcher.top?.isFirst ?? true)
      : _watcher.top?.settings.name == homeRoute;

  /// Whether the initial welcome screen is currently on top.
  bool get _welcomeIsCurrent =>
      !startsAtHome && (_watcher.top?.isFirst ?? true) && !_homeIsCurrent;

  /// Whether either the welcome screen or the home hub is currently on top.
  bool get _topLevelIsCurrent => _homeIsCurrent || _welcomeIsCurrent;

  /// Opens the screen made by [build] on top. [build] gets a check that is
  /// true only while the new screen is the current one: its buttons ask it
  /// first, so a second tap that still reaches a screen already covered by
  /// the next one does nothing.
  ///
  /// A screen that uses [game] keeps it alive until the screen is gone.
  MaterialPageRoute<void> _route(
    Widget Function(bool Function() isCurrent) build, {
    IGameViewModel? game,
    RouteSettings? settings,
  }) {
    late final MaterialPageRoute<void> route;
    final screen = build(() => route.isCurrent);
    route = MaterialPageRoute<void>(builder: (_) => screen, settings: settings);
    if (game != null) {
      _hold(game, route);
    }
    return route;
  }

  void _push(
    Widget Function(bool Function() isCurrent) build, {
    IGameViewModel? game,
    RouteSettings? settings,
  }) => _navigator.push<void>(_route(build, game: game, settings: settings));

  void _replace(
    Widget Function(bool Function() isCurrent) build, {
    IGameViewModel? game,
    RouteSettings? settings,
  }) => _navigator.pushReplacement<void, void>(
    _route(build, game: game, settings: settings),
  );

  /// How many screens use each game view model. The game screen and then the
  /// result screen share one, and the result can start the game again, so it
  /// is disposed only when the last of them is gone. The new screen is
  /// counted before the old one leaves, so a replacement never drops it.
  final Map<IGameViewModel, int> _users = Map.identity();

  void _hold(IGameViewModel game, TransitionRoute<void> route) {
    _users[game] = (_users[game] ?? 0) + 1;
    unawaited(
      route.completed.then((_) {
        final left = (_users[game] ?? 1) - 1;
        if (left > 0) {
          _users[game] = left;
        } else {
          _users.remove(game);
          game.dispose();
        }
      }),
    );
  }

  /// Opens the variant menu from the welcome screen.
  void openHome() {
    if (startsAtHome || _homeIsCurrent || !(_watcher.top?.isFirst ?? true)) {
      return;
    }
    _replace(
      (_) => HomeScreen(
        viewModel: dependencies.home,
        onPlay: (variant) => unawaited(play(variant)),
        onContinue: continueGame,
        onOpenSettings: openSettings,
        onOpenLeaderboard: dependencies.online ? openLeaderboard : null,
        onOpenAccount: dependencies.online ? openAccount : null,
      ),
      settings: const RouteSettings(name: homeRoute),
    );
  }

  /// A new game of [variant]: its level selection, or the game itself.
  Future<void> play(IPlayableVariant variant) async {
    if (!_homeIsCurrent) {
      return;
    }
    final descriptor = variant.descriptor();
    if (descriptor.hasLevels) {
      _push(
        (isCurrent) => LevelSelectScreen(
          viewModel: dependencies.levels,
          gameId: descriptor.gameId,
          routeObserver: routes,
          onOpenLevel: (level) {
            if (isCurrent()) {
              unawaited(_startNew(variant, Optional.of(level)));
            }
          },
          onOpenSettings: () {
            if (isCurrent()) {
              _pushSettings();
            }
          },
          onOpenLeaderboard: dependencies.online
              ? () {
                  if (isCurrent()) {
                    _pushLeaderboard();
                  }
                }
              : null,
          onOpenAccount: dependencies.online
              ? () {
                  if (isCurrent()) {
                    _pushAccount();
                  }
                }
              : null,
        ),
      );
    } else {
      await _startNew(variant, const Optional.empty());
    }
  }

  /// Continues the saved game of [variant].
  void continueGame(IPlayableVariant variant) {
    if (_homeIsCurrent) {
      _openGame(variant, const ContinueSavedGame());
    }
  }

  void openSettings() {
    if (_topLevelIsCurrent) {
      _pushSettings();
    }
  }

  void openLeaderboard() {
    if (_homeIsCurrent) {
      _pushLeaderboard();
    }
  }

  void openAccount({bool register = false}) {
    if (_topLevelIsCurrent) {
      _pushAccount(register: register);
    }
  }

  void openRegister() => openAccount(register: true);

  void _pushSettings() {
    _push(
      (_) => SettingsScreen(
        viewModel: dependencies.settings,
        catalog: dependencies.catalog,
        offlineBuild: !dependencies.online,
        playSound: dependencies.playSound,
      ),
    );
  }

  void _pushLeaderboard() {
    _push(
      (_) => LeaderboardScreen(
        viewModel: dependencies.leaderboard,
        catalog: dependencies.catalog,
      ),
    );
  }

  void _pushAccount({bool register = false}) {
    _push(
      (isCurrent) => LoginScreen(
        viewModel: dependencies.login,
        initialRegister: register,
        onSignedIn: () {
          // The answer can arrive after the player pressed Back: popping
          // again would close the screen underneath.
          if (!isCurrent()) {
            return;
          }
          _navigator.pop();
          final context = navigatorKey.currentContext;
          if (context != null) {
            alertKey.currentState?.show(
              AppLocalizations.of(context).authSignedIn,
              kind: AlertKind.information,
            );
          }
        },
      ),
    );
  }

  Future<void> _startNew(
    IPlayableVariant variant,
    Optional<LevelId> level,
  ) async {
    if (_starting) {
      return;
    }
    _starting = true;
    try {
      // An unreadable save is not asked about: it cannot be continued anyway.
      final saved = await variant.hasSavedGame();
      if (saved case Success(value: true)) {
        if (!await _confirmReplace()) {
          return;
        }
      }
      _openGame(variant, StartNewGame(level));
    } finally {
      _starting = false;
    }
  }

  Future<bool> _confirmReplace() async {
    final context = navigatorKey.currentContext;
    if (context == null) {
      return false;
    }
    final l10n = AppLocalizations.of(context);
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.replaceSavedTitle),
        content: Text(l10n.replaceSavedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.replaceSavedConfirm),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  void _openGame(IPlayableVariant variant, GameLaunch launch) {
    dependencies.prepareSounds(variant.descriptor().gameId);
    final game = variant.createGameViewModel();
    _push(
      (isCurrent) => _gameScreen(variant, game, launch, isCurrent),
      game: game,
    );
  }

  Widget _gameScreen(
    IPlayableVariant variant,
    IGameViewModel game,
    GameLaunch launch,
    bool Function() isCurrent,
  ) => GameScreen(
    viewModel: game,
    launch: launch,
    playSound: dependencies.playSound,
    onProgressChanged: (gameId, score) =>
        unawaited(_checkThemeUnlocks(gameId, score)),
    onFinished: (result) {
      // The player may have left while the end of the game was shown.
      if (isCurrent()) {
        _showResult(variant, game, result);
      }
    },
    onExit: () {
      if (isCurrent()) {
        _navigator.pop();
      }
    },
  );

  Future<void> _checkThemeUnlocks(GameId gameId, int score) async {
    _pendingUnlockCheck = (gameId, score);
    if (_checkingUnlocks) {
      return;
    }
    _checkingUnlocks = true;
    try {
      while (_pendingUnlockCheck != null) {
        final (id, points) = _pendingUnlockCheck!;
        _pendingUnlockCheck = null;
        final answer = await dependencies.checkThemeUnlocks(
          CheckThemeUnlocks(
            gameId: Optional.of(id),
            score: Optional.of(points),
          ),
        );
        if (answer case Success(value: final unlocked)
            when unlocked.isNotEmpty) {
          unawaited(dependencies.settings.refreshThemes());
          final context = navigatorKey.currentContext;
          if (context != null && context.mounted) {
            final l10n = AppLocalizations.of(context);
            final names = [
              for (final themeId in unlocked) l10n.themeName(themeId),
            ].join(', ');
            final unlockedTheme = hexaThemeOf(unlocked.first);
            alertKey.currentState?.celebrate(
              l10n.themeUnlockedAlert(names),
              colors: [
                unlockedTheme.accent,
                ...unlockedTheme.pieceColors.values,
              ],
            );
          }
        }
      }
    } finally {
      _checkingUnlocks = false;
    }
  }

  void _showResult(
    IPlayableVariant variant,
    IGameViewModel game,
    GameResult result,
  ) {
    final maxStars = switch (variant.descriptor().maxStars) {
      Present(value: final stars) => stars,
      Empty() => 0,
    };
    _replace(
      (isCurrent) => ResultScreen(
        viewModel: dependencies.createResult(game, result),
        maxStars: maxStars,
        onStarted: () {
          if (isCurrent()) {
            _replace(
              (next) =>
                  _gameScreen(variant, game, const ShowRunningGame(), next),
              game: game,
            );
          }
        },
        onHome: () {
          if (isCurrent()) {
            _navigator.popUntil(_isHomeRoute);
          }
        },
      ),
      game: game,
    );
  }
}

/// Knows the screen on top, and asks for the home cards again when a screen
/// closes over the home screen. A dialog is not a screen: closing one does
/// not refresh anything.
class _RouteWatcher extends NavigatorObserver {
  _RouteWatcher({required this._isHome, required this._onHome});

  final bool Function(Route<dynamic>? route) _isHome;
  final void Function() _onHome;

  /// The route on top of the stack, a dialog included.
  Route<dynamic>? top;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    top = route;
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    top = newRoute;
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    top = previousRoute;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    top = previousRoute;
    if (route is PageRoute && _isHome(previousRoute)) {
      _onHome();
    }
  }
}
