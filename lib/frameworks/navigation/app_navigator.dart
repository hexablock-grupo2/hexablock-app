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
import 'app_dependencies.dart';

/// Moves between the screens: what each button opens, the question before a
/// new game replaces a saved one, and the way from a game to its result.
class AppNavigator {
  AppNavigator({
    required this.dependencies,
    required this.navigatorKey,
    required this.messengerKey,
  });

  final AppDependencies dependencies;
  final GlobalKey<NavigatorState> navigatorKey;
  final GlobalKey<ScaffoldMessengerState> messengerKey;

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

  /// True from a push until the end of that frame.
  bool _pushedThisFrame = false;

  NavigatorState get _navigator => navigatorKey.currentState!;

  /// Opens [screen] on top. A second request before the next frame, such as
  /// a double tap, is ignored: after that frame the new screen covers the
  /// one below, which can no longer be tapped.
  void _push(Widget screen) {
    if (_pushedThisFrame) {
      return;
    }
    _pushedThisFrame = true;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _pushedThisFrame = false,
    );
    _navigator.push<void>(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _replace(Widget screen) {
    _navigator.pushReplacement<void, void>(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  /// A new game of [variant]: its level selection, or the game itself.
  Future<void> play(IPlayableVariant variant) async {
    final descriptor = variant.descriptor();
    if (descriptor.hasLevels) {
      _push(
        LevelSelectScreen(
          viewModel: dependencies.levels,
          gameId: descriptor.gameId,
          routeObserver: routes,
          onOpenLevel: (level) => _startNew(variant, Optional.of(level)),
        ),
      );
    } else {
      await _startNew(variant, const Optional.empty());
    }
  }

  /// Continues the saved game of [variant].
  void continueGame(IPlayableVariant variant) =>
      _openGame(variant, const ContinueSavedGame());

  void openSettings() => _push(
    SettingsScreen(
      viewModel: dependencies.settings,
      catalog: dependencies.catalog,
      offlineBuild: !dependencies.online,
    ),
  );

  void openLeaderboard() => _push(
    LeaderboardScreen(
      viewModel: dependencies.leaderboard,
      catalog: dependencies.catalog,
    ),
  );

  void openAccount() => _push(
    LoginScreen(
      viewModel: dependencies.login,
      onSignedIn: () {
        _navigator.pop();
        final context = navigatorKey.currentContext;
        if (context != null) {
          messengerKey.currentState
            ?..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(AppLocalizations.of(context).authSignedIn),
              ),
            );
        }
      },
    ),
  );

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
    if (_pushedThisFrame) {
      return;
    }
    _push(_gameScreen(variant, variant.createGameViewModel(), launch));
  }

  Widget _gameScreen(
    IPlayableVariant variant,
    IGameViewModel game,
    GameLaunch launch,
  ) => GameScreen(
    viewModel: game,
    launch: launch,
    onFinished: (result) => _showResult(variant, game, result),
    onExit: () => _navigator.pop(),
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
      ResultScreen(
        viewModel: dependencies.createResult(game, result),
        maxStars: maxStars,
        onStarted: () =>
            _replace(_gameScreen(variant, game, const ShowRunningGame())),
        onHome: () => _navigator.popUntil((route) => route.isFirst),
      ),
    );
  }
}

/// Asks for the home cards again when a screen closes over the home screen.
/// A dialog is not a screen: closing one does not refresh anything.
class _RouteWatcher extends NavigatorObserver {
  _RouteWatcher(this._onHome);

  final void Function() _onHome;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute && (previousRoute?.isFirst ?? false)) {
      _onHome();
    }
  }
}
