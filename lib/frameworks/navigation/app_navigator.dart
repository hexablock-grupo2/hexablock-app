import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../presentation/game/game_launch.dart';
import '../presentation/game/game_screen.dart';
import '../presentation/leaderboard/leaderboard_screen.dart';
import '../presentation/levels/level_select_screen.dart';
import '../presentation/login/login_screen.dart';
import '../presentation/result/result_screen.dart';
import '../presentation/settings/settings_screen.dart';
import '../presentation/widgets/alert_layer.dart';
import 'app_dependencies.dart';

/// Moves between the screens: what each button opens, the question before a
/// new game replaces a saved one, and the way from a game to its result.
class AppNavigator {
  AppNavigator({
    required this.dependencies,
    required this.navigatorKey,
    required this.alertKey,
  });

  final AppDependencies dependencies;
  final GlobalKey<NavigatorState> navigatorKey;

  /// The layer that shows the alert cards above every screen.
  final GlobalKey<AlertLayerState> alertKey;

  /// Refreshes the home cards whenever the player comes back to the home
  /// screen, so a new save or a new star shows at once.
  late final _RouteWatcher _watcher = _RouteWatcher(
    () => dependencies.home.open(),
  );

  NavigatorObserver get observer => _watcher;

  /// Tells the screens that are shown again (the level selection after a
  /// game) to read their data once more.
  final RouteObserver<ModalRoute<void>> routes =
      RouteObserver<ModalRoute<void>>();

  /// True while the saved game is being looked up, so a second tap on a card
  /// does not open a second game.
  bool _starting = false;

  NavigatorState get _navigator => navigatorKey.currentState!;

  /// Whether the home screen is the one the player sees and can use.
  bool get _homeIsCurrent => _watcher.top?.isFirst ?? true;

  /// Opens the screen made by [build] on top. [build] gets a check that is
  /// true only while the new screen is the current one: its buttons ask it
  /// first, so a second tap that still reaches a screen already covered by
  /// the next one does nothing.
  ///
  /// A screen that uses [game] keeps it alive until the screen is gone.
  void _push(
    Widget Function(bool Function() isCurrent) build, {
    IGameViewModel? game,
  }) {
    late final MaterialPageRoute<void> route;
    final screen = build(() => route.isCurrent);
    route = MaterialPageRoute<void>(builder: (_) => screen);
    if (game != null) {
      _hold(game, route);
    }
    _navigator.push<void>(route);
  }

  void _replace(
    Widget Function(bool Function() isCurrent) build, {
    IGameViewModel? game,
  }) {
    late final MaterialPageRoute<void> route;
    final screen = build(() => route.isCurrent);
    route = MaterialPageRoute<void>(builder: (_) => screen);
    if (game != null) {
      _hold(game, route);
    }
    _navigator.pushReplacement<void, void>(route);
  }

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
    if (_homeIsCurrent) {
      _push(
        (_) => SettingsScreen(
          viewModel: dependencies.settings,
          catalog: dependencies.catalog,
          offlineBuild: !dependencies.online,
          playSound: dependencies.playSound,
        ),
      );
    }
  }

  void openLeaderboard() {
    if (_homeIsCurrent) {
      _push(
        (_) => LeaderboardScreen(
          viewModel: dependencies.leaderboard,
          catalog: dependencies.catalog,
        ),
      );
    }
  }

  void openAccount() {
    if (_homeIsCurrent) {
      _push(
        (isCurrent) => LoginScreen(
          viewModel: dependencies.login,
          onSignedIn: () {
            // The answer can arrive after the player pressed Back: popping
            // again would close the home screen.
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
            _navigator.popUntil((route) => route.isFirst);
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
  _RouteWatcher(this._onHome);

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
    if (route is PageRoute && (previousRoute?.isFirst ?? false)) {
      _onHome();
    }
  }
}
