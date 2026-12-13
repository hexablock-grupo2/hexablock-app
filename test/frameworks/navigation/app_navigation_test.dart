import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/app/hexablock_app.dart';
import 'package:hexablock_app/frameworks/navigation/app_dependencies.dart';
import 'package:hexablock_app/frameworks/navigation/app_navigator.dart';
import 'package:hexablock_app/frameworks/navigation/hexablock_root.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';
import 'package:hexablock_app/frameworks/presentation/home/home_screen.dart';
import 'package:hexablock_app/frameworks/presentation/leaderboard/leaderboard_screen.dart';
import 'package:hexablock_app/frameworks/presentation/levels/level_select_screen.dart';
import 'package:hexablock_app/frameworks/presentation/result/result_screen.dart';
import 'package:hexablock_app/frameworks/presentation/settings/settings_screen.dart';
import 'package:hexablock_app/frameworks/presentation/welcome/welcome_screen.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/alert_layer.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_tap.dart';
import '../../support/game_fakes.dart';
import '../../support/pump_screen.dart';
import '../../support/stub_services.dart';

/// The whole app on fakes: four games, stubbed services, real view models.
class _World {
  _World({this.online = true}) {
    catalog = catalogOf([lines, fit, sort, merge]);
    settingsQuery = StubQuery.success(const UserSettings.defaults());
    levelsQuery = StubQuery.success(_levelSlots());
    syncProgress = StubCommand<SyncProgress, void>.success(null);
    loginCommand = StubCommand<Login, void>.success(null);
    checkThemeUnlocks = StubCommand<CheckThemeUnlocks, List<String>>.success(
      const [],
    );
    dependencies = AppDependencies(
      catalog: catalog,
      home: HomeViewModel(
        catalog: catalog,
        syncProgress: syncProgress,
        syncLeaderboard: StubCommand<SyncLeaderboard, void>.success(null),
      ),
      settings: SettingsViewModel(
        getSettings: settingsQuery,
        changeLanguage: StubCommand<ChangeLanguage, void>.success(null),
        setSoundMuted: StubCommand<SetSoundMuted, void>.success(null),
        setMusicMuted: StubCommand<SetMusicMuted, void>.success(null),
        setSoundVolume: StubCommand<SetSoundVolume, void>.success(null),
        setMusicVolume: StubCommand<SetMusicVolume, void>.success(null),
        chooseMusic: StubCommand<ChooseMusic, void>.success(null),
        chooseTheme: StubCommand<ChooseTheme, void>.success(null),
        resetProgress: StubCommand<ResetProgress, void>.success(null),
        supportedLanguages: const ['es', 'en'],
        musicTracks: const ['guitar', 'uke', 'piano'],
        themes: const ['default', 'paper'],
      ),
      login: LoginViewModel(
        login: loginCommand,
        register: StubCommand<RegisterUser, void>.success(null),
        syncProgress: syncProgress,
        logout: StubCommand<Logout, void>.success(null),
        getAuthStatus: StubQuery<GetAuthStatus, bool>.success(false),
      ),
      leaderboard: LeaderboardViewModel(
        leaderboard: StubQuery<GetLeaderboard, List<LeaderboardEntry>>.success(
          const [LeaderboardEntry(rank: 1, player: 'ana', score: 900)],
        ),
        levels: levelsQuery,
        catalog: catalog,
      ),
      levels: LevelSelectViewModel(levels: levelsQuery, catalog: catalog),
      createResult: (game, result) =>
          ResultViewModel(game: game, result: result, levels: levelsQuery),
      checkThemeUnlocks: checkThemeUnlocks.execute,
      online: online,
      playSound: heard.add,
    );
  }

  /// The sound effects that the screens played.
  final List<String> heard = [];

  final bool online;
  final lines = FakeVariant('hexa-lines');
  final fit = FakeVariant(
    'hexa-fit',
    hasLevels: true,
    unit: LeaderboardUnit.stars,
  );
  final sort = FakeVariant('hexa-sort', hasLevels: true);
  final merge = FakeVariant('hexa-merge');
  late final VariantCatalog catalog;
  late final StubCommand<SyncProgress, void> syncProgress;
  late final StubCommand<Login, void> loginCommand;
  late final StubQuery<GetUserSettings, UserSettings> settingsQuery;
  late final StubQuery<GetLevelSelection, List<LevelSlot>> levelsQuery;
  late final StubCommand<CheckThemeUnlocks, List<String>> checkThemeUnlocks;
  late final AppDependencies dependencies;

  FakeGameViewModel get linesGame =>
      lines.createGameViewModel() as FakeGameViewModel;

  Widget get app => HexaBlockRoot(dependencies: dependencies);
}

List<LevelSlot> _levelSlots() => [
  for (var order = 1; order <= 3; order++)
    LevelSlot(
      levelId: LevelId('hexa-fit-0$order'),
      order: order,
      unlocked: order <= 2,
      completed: false,
      stars: 0,
    ),
];

/// The navigator of [world] on an app whose home is an empty box, so a test
/// can call it directly, as fast as it likes.
Future<AppNavigator> _bareNavigator(WidgetTester tester, _World world) async {
  setScreenSize(tester, const Size(360, 1200));
  final navigator = AppNavigator(
    dependencies: world.dependencies,
    navigatorKey: GlobalKey<NavigatorState>(),
    alertKey: GlobalKey<AlertLayerState>(),
  );
  await tester.pumpWidget(
    HexaBlockApp(
      navigatorKey: navigator.navigatorKey,
      alertKey: navigator.alertKey,
      navigatorObservers: [navigator.observer, navigator.routes],
      home: const SizedBox(),
    ),
  );
  await tester.pumpAndSettle();
  return navigator;
}

Future<void> _start(
  WidgetTester tester,
  _World world, {
  bool enterHome = true,
}) async {
  setScreenSize(tester, const Size(360, 1200));
  await world.dependencies.settings.load();
  await tester.pumpWidget(world.app);
  await tester.pumpAndSettle();
  if (enterHome) {
    await tester.tap(
      find.descendant(
        of: find.byType(WelcomeScreen),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _tapPlay(WidgetTester tester, int card) async {
  await tester.tap(find.text('Play').at(card));
  await tester.pumpAndSettle();
}

void main() {
  group('play', () {
    testWidgets('should_open_the_game_when_play_is_tapped_on_an_endless_game', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);

      // Act
      await _tapPlay(tester, 0);

      // Assert
      expect(find.byType(GameScreen), findsOneWidget);
      expect(world.linesGame.started, [const Optional<LevelId>.empty()]);
    });

    testWidgets('should_open_the_level_selection_when_the_game_has_levels', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);

      // Act
      await _tapPlay(tester, 1);

      // Assert
      expect(find.byType(GameScreen), findsNothing);
      expect(find.bySemanticsLabel('Level 1'), findsNothing);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('should_start_that_level_when_a_level_is_tapped', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 1);

      // Act
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();

      // Assert
      final game = world.fit.createGameViewModel() as FakeGameViewModel;
      expect(game.started, [const Optional.of(LevelId('hexa-fit-02'))]);
      expect(find.byType(GameScreen), findsOneWidget);
    });

    testWidgets('should_continue_the_saved_game_when_continue_is_tapped', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      world.lines.saved = const Success(true);
      await _start(tester, world);

      // Act
      await tester.tap(find.text('Continue').first);
      await tester.pumpAndSettle();

      // Assert
      expect(world.linesGame.continued, 1);
      expect(world.linesGame.started, isEmpty);
    });

    testWidgets('should_leave_the_game_when_exit_is_chosen_in_the_pause_menu', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);

      // Act
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit to menu'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(GameScreen), findsNothing);
      expect(find.text('HEXA LINES'), findsOneWidget);
    });
  });

  group('level selection', () {
    testWidgets('should_reload_the_levels_when_back_returns_after_a_win', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 1);
      final lockedBefore = find.byIcon(Icons.lock_rounded).evaluate().length;
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      world.levelsQuery.handler = (_) async => Success([
        for (var order = 1; order <= 3; order++)
          LevelSlot(
            levelId: LevelId('hexa-fit-0$order'),
            order: order,
            unlocked: true,
            completed: order <= 2,
            stars: order <= 2 ? 3 : 0,
          ),
      ]);
      final game = world.fit.createGameViewModel() as FakeGameViewModel;
      game.emit(
        buildState(
          gameId: 'hexa-fit',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-fit')),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(lockedBefore, 1);
      expect(find.byIcon(Icons.lock_rounded), findsNothing);
      expect(find.text('3'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(6));
    });

    testWidgets('should_keep_the_old_levels_when_the_reload_fails', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 1);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      world.levelsQuery.handler = (_) async =>
          const Failure(AppError.storageUnavailable());

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Retry'), findsNothing);
      expect(find.text('2'), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    });
  });

  group('replace a saved game', () {
    testWidgets('should_ask_before_replacing_when_a_game_is_saved', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      world.lines.saved = const Success(true);
      await _start(tester, world);

      // Act
      await tester.tap(find.text('New game').first);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Replace the saved game?'), findsOneWidget);
      expect(world.linesGame.started, isEmpty);
    });

    testWidgets('should_start_the_new_game_when_replacing_is_confirmed', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      world.lines.saved = const Success(true);
      await _start(tester, world);
      await tester.tap(find.text('New game').first);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Replace'));
      await tester.pumpAndSettle();

      // Assert
      expect(world.linesGame.started, [const Optional<LevelId>.empty()]);
      expect(find.byType(GameScreen), findsOneWidget);
    });

    testWidgets('should_keep_the_saved_game_when_replacing_is_cancelled', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      world.lines.saved = const Success(true);
      await _start(tester, world);
      await tester.tap(find.text('New game').first);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Assert
      expect(world.linesGame.started, isEmpty);
      expect(find.byType(GameScreen), findsNothing);
    });

    testWidgets('should_not_ask_when_the_saved_game_cannot_be_read', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      world.lines.saved = const Failure(AdapterErrors.unreadableData);
      await _start(tester, world);

      // Act
      await tester.tap(find.text('Start new').first);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Replace the saved game?'), findsNothing);
      expect(world.linesGame.started, [const Optional<LevelId>.empty()]);
    });
  });

  group('double taps and dialogs', () {
    testWidgets('should_open_one_game_when_continue_is_asked_twice', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      world.lines.saved = const Success(true);
      final navigator = await _bareNavigator(tester, world);

      // Act
      navigator
        ..continueGame(world.lines)
        ..continueGame(world.lines);
      await tester.pumpAndSettle();

      // Assert
      expect(world.linesGame.continued, 1);
      expect(find.byType(GameScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(GameScreen), findsNothing);
    });

    testWidgets('should_open_one_screen_when_settings_is_asked_twice', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      final navigator = await _bareNavigator(tester, world);

      // Act
      navigator
        ..openSettings()
        ..openSettings();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SettingsScreen), findsNothing);
    });

    testWidgets('should_open_a_screen_again_when_the_first_one_was_closed', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Mute music'), findsOneWidget);
    });

    testWidgets('should_not_refresh_home_when_a_dialog_closes', (tester) async {
      // Arrange
      final world = _World();
      world.lines.saved = const Success(true);
      await _start(tester, world);
      await tester.tap(find.text('New game').first);
      await tester.pumpAndSettle();
      final syncsBefore = world.syncProgress.calls.length;

      // Act
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Assert
      expect(world.syncProgress.calls.length, syncsBefore);
    });

    testWidgets('should_refresh_home_when_a_screen_closes', (tester) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      final syncsBefore = world.syncProgress.calls.length;

      // Act
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Assert
      expect(world.syncProgress.calls.length, syncsBefore + 1);
    });
  });

  group('double taps a moment apart', () {
    const gap = Duration(milliseconds: 150);

    Future<void> tapTwice(WidgetTester tester, Finder target) async {
      await tester.tap(target);
      await tester.pump(gap);
      await tester.tap(target, warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    testWidgets('should_start_one_game_when_play_is_tapped_twice', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);

      // Act
      await tapTwice(tester, find.text('Play').at(0));

      // Assert
      expect(world.linesGame.started, hasLength(1));
      expect(find.byType(GameScreen), findsOneWidget);
    });

    testWidgets('should_continue_one_game_when_continue_is_tapped_twice', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      world.lines.saved = const Success(true);
      await _start(tester, world);

      // Act
      await tapTwice(tester, find.text('Continue').first);

      // Assert
      expect(world.linesGame.continued, 1);
      expect(find.byType(GameScreen), findsOneWidget);
    });

    testWidgets('should_open_one_level_selection_when_play_is_tapped_twice', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);

      // Act
      await tapTwice(tester, find.text('Play').at(1));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('2'), findsNothing);
      expect(find.text('HEXA FIT'), findsOneWidget);
    });

    testWidgets('should_open_one_screen_when_settings_is_tapped_twice', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);

      // Act
      await tapTwice(tester, find.byTooltip('Settings'));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SettingsScreen), findsNothing);
    });

    testWidgets('should_open_one_screen_when_the_leaderboard_is_tapped_twice', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);

      // Act
      await tapTwice(tester, find.byTooltip('Leaderboard'));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(LeaderboardScreen), findsNothing);
    });

    testWidgets(
      'should_ask_once_and_start_nothing_when_a_tile_is_tapped_twice',
      (tester) async {
        // Arrange
        final world = _World();
        await _start(tester, world);
        await _tapPlay(tester, 1);
        world.fit.saved = const Success(true);

        // Act
        await tester.tap(find.text('2'));
        await tester.pump();
        await tester.pump(gap);
        final dialogs = find.byType(AlertDialog).evaluate().length;
        await tester.tap(find.text('2'), warnIfMissed: false);
        await tester.pumpAndSettle();

        // Assert
        final game = world.fit.createGameViewModel() as FakeGameViewModel;
        expect(dialogs, 1);
        expect(find.byType(AlertDialog), findsNothing);
        expect(game.started, isEmpty);
      },
    );

    testWidgets('should_start_one_level_when_a_tile_is_tapped_twice', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 1);

      // Act
      await tapTwice(tester, find.text('2'));

      // Assert
      final game = world.fit.createGameViewModel() as FakeGameViewModel;
      expect(game.started, hasLength(1));
      expect(find.byType(GameScreen), findsOneWidget);
    });

    testWidgets('should_start_one_game_when_new_game_is_tapped_twice', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);
      final game = world.linesGame;
      game.emit(
        buildState(
          gameId: 'hexa-lines',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-lines')),
        ),
      );
      await tester.pumpAndSettle();
      game.emit(buildState(gameId: 'hexa-lines'));

      // Act
      await tapTwice(tester, find.text('New game'));

      // Assert
      expect(game.started, hasLength(2));
      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.text('VICTORY!'), findsNothing);
    });

    testWidgets(
      'should_leave_only_one_screen_when_back_to_home_is_tapped_twice',
      (tester) async {
        // Arrange
        final world = _World();
        await _start(tester, world);
        await _tapPlay(tester, 0);
        world.linesGame.emit(
          buildState(
            gameId: 'hexa-lines',
            outcome: GameOutcome.victory,
            result: Optional.of(buildResult(gameId: 'hexa-lines')),
          ),
        );
        await tester.pumpAndSettle();

        // Act
        await tapTwice(tester, find.text('Back to home'));

        // Assert
        expect(find.text('HEXA LINES'), findsOneWidget);
        expect(find.byType(GameScreen), findsNothing);
      },
    );

    testWidgets('should_leave_only_the_game_when_exit_is_tapped_twice', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 1);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();

      // Act
      await tapTwice(tester, find.text('Exit to menu'));

      // Assert
      expect(find.byType(GameScreen), findsNothing);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('should_open_a_game_again_when_the_player_came_back', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await tapTwice(tester, find.text('Play').at(0));
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit to menu'));
      await tester.pumpAndSettle();

      // Act
      await tapTwice(tester, find.text('Play').at(0));

      // Assert
      expect(world.linesGame.started, hasLength(2));
      expect(find.byType(GameScreen), findsOneWidget);
    });
  });

  group('the game view model', () {
    testWidgets('should_dispose_the_game_when_the_player_leaves_it', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);
      final disposedInPlay = world.linesGame.disposed;

      // Act
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit to menu'));
      await tester.pumpAndSettle();

      // Assert
      expect(disposedInPlay, 0);
      expect(world.linesGame.disposed, 1);
    });

    testWidgets('should_keep_the_game_while_the_result_can_start_it_again', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);
      final game = world.linesGame;
      game.emit(
        buildState(
          gameId: 'hexa-lines',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-lines')),
        ),
      );
      await tester.pumpAndSettle();
      final onResult = game.disposed;
      game.emit(buildState(gameId: 'hexa-lines'));

      // Act
      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();
      final onNewGame = game.disposed;
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit to menu'));
      await tester.pumpAndSettle();

      // Assert
      expect(onResult, 0);
      expect(onNewGame, 0);
      expect(game.disposed, 1);
    });

    testWidgets('should_dispose_the_game_when_the_player_goes_home', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);
      final game = world.linesGame;
      game.emit(
        buildState(
          gameId: 'hexa-lines',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-lines')),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Back to home'));
      await tester.pumpAndSettle();

      // Assert
      expect(game.disposed, 1);
    });
  });

  group('a screen that is already covered', () {
    testWidgets('should_ignore_a_second_play_when_home_is_covered', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      final home = tester.widget<HomeScreen>(find.byType(HomeScreen));
      home.onPlay(world.lines);
      await tester.pump(const Duration(milliseconds: 150));

      // Act
      home.onPlay(world.lines);
      home.onContinue(world.lines);
      home.onOpenSettings();
      await tester.pumpAndSettle();

      // Assert
      expect(world.linesGame.started, hasLength(1));
      expect(world.linesGame.continued, 0);
      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.byType(GameScreen), findsOneWidget);
    });

    testWidgets('should_ignore_a_second_level_when_the_levels_are_covered', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 1);
      final levels = tester.widget<LevelSelectScreen>(
        find.byType(LevelSelectScreen),
      );
      levels.onOpenLevel(const LevelId('hexa-fit-01'));
      await tester.pump(const Duration(milliseconds: 150));

      // Act
      levels.onOpenLevel(const LevelId('hexa-fit-02'));
      await tester.pumpAndSettle();

      // Assert
      final game = world.fit.createGameViewModel() as FakeGameViewModel;
      expect(game.started, [const Optional.of(LevelId('hexa-fit-01'))]);
    });

    testWidgets('should_ignore_a_second_exit_when_the_game_is_closing', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 1);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      final game = tester.widget<GameScreen>(find.byType(GameScreen));
      game.onExit();

      // Act
      await tester.pump(const Duration(milliseconds: 150));
      game.onExit();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(GameScreen), findsNothing);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('should_ignore_a_second_start_when_the_result_is_covered', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);
      final game = world.linesGame;
      game.emit(
        buildState(
          gameId: 'hexa-lines',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-lines')),
        ),
      );
      await tester.pumpAndSettle();
      game.emit(buildState(gameId: 'hexa-lines'));
      final result = tester.widget<ResultScreen>(find.byType(ResultScreen));
      result.onStarted();
      await tester.pump(const Duration(milliseconds: 150));

      // Act
      result.onStarted();
      result.onHome();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.byType(ResultScreen), findsNothing);
    });
  });

  group('sounds', () {
    testWidgets('should_play_the_sounds_of_a_turn_when_it_is_shown', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);

      // Act
      world.linesGame.emit(
        buildState(
          gameId: 'hexa-lines',
          animation: const Optional.of(
            TurnAnimation(
              length: Duration(milliseconds: 100),
              cues: [SoundCue(at: Duration.zero, sound: 'place')],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(world.heard, ['place']);
    });

    testWidgets('should_sound_a_warning_when_a_card_is_shown', (tester) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);
      world.linesGame.playFailure = const AppError('new', 'Something new.');

      // Act
      await tapBoardCell(tester, 0, 0);

      // Assert
      expect(world.heard, ['warn']);
    });
  });

  group('result', () {
    testWidgets('should_show_the_result_when_the_game_ends', (tester) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);

      // Act
      world.linesGame.emit(
        buildState(
          gameId: 'hexa-lines',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-lines')),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(GameScreen), findsNothing);
      expect(find.text('VICTORY!'), findsOneWidget);
    });

    testWidgets('should_show_no_result_when_the_player_left_before_it', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);
      world.linesGame.emit(
        buildState(
          gameId: 'hexa-lines',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-lines')),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1450));

      // Act
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ResultScreen), findsNothing);
      expect(find.byType(GameScreen), findsNothing);
      expect(find.text('HEXA LINES'), findsOneWidget);
    });

    testWidgets('should_stay_above_the_result_when_a_card_is_shown', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);
      final game = world.linesGame
        ..playFailure = const AppError('a-new-reason', 'Something new.');
      await tapBoardCell(tester, 0, 0);
      expect(find.text('That move is not allowed.'), findsOneWidget);

      // Act
      game.emit(
        buildState(
          gameId: 'hexa-lines',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-lines')),
        ),
      );
      await tester.pump();
      // A tap skips the moment that tells how the game ended.
      await tester.tapAt(const Offset(180, 600));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Assert
      expect(find.byType(GameScreen), findsNothing);
      expect(find.text('VICTORY!'), findsOneWidget);
      expect(find.text('That move is not allowed.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Navigator),
          matching: find.byKey(AlertLayer.cardKey),
        ),
        findsNothing,
      );
    });

    testWidgets('should_start_another_game_when_new_game_is_tapped', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);
      final game = world.linesGame;
      game.emit(
        buildState(
          gameId: 'hexa-lines',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-lines')),
        ),
      );
      await tester.pumpAndSettle();
      game.emit(buildState(gameId: 'hexa-lines'));

      // Act
      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();

      // Assert
      expect(game.started, hasLength(2));
      expect(find.byType(GameScreen), findsOneWidget);
    });

    testWidgets('should_show_the_home_cards_again_when_home_is_tapped', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 0);
      world.lines.saved = const Success(true);
      world.linesGame.emit(
        buildState(
          gameId: 'hexa-lines',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-lines')),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Back to home'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('HEXA LINES'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });
  });

  group('buttons of the home screen', () {
    testWidgets('should_open_the_settings_when_the_settings_button_is_tapped', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);

      // Act
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Mute music'), findsOneWidget);
    });

    testWidgets('should_switch_the_language_when_one_is_chosen_in_settings', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.widgetWithText(ChoiceChip, 'Español'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Jugar'), findsWidgets);
      expect(find.text('Play'), findsNothing);
    });

    testWidgets('should_start_in_the_saved_language_when_settings_say_so', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      world.settingsQuery.handler = (_) async => const Success(
        UserSettings(
          language: Optional.of('es'),
          soundMuted: false,
          musicMuted: false,
        ),
      );

      // Act
      await _start(tester, world);

      // Assert
      expect(find.text('Jugar'), findsWidgets);
    });

    testWidgets('should_open_the_leaderboard_when_its_button_is_tapped', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);

      // Act
      await tester.tap(find.byTooltip('Leaderboard'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('ana'), findsOneWidget);
    });

    testWidgets('should_open_the_account_when_its_button_is_tapped', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);

      // Act
      await tester.tap(find.byTooltip('Account'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byKey(const ValueKey('auth-email')), findsOneWidget);
    });

    testWidgets('should_return_home_and_say_so_when_the_player_signs_in', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await tester.tap(find.byTooltip('Account'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('auth-email')),
        'ana@hexablock.dev',
      );
      await tester.enterText(
        find.byKey(const ValueKey('auth-password')),
        'secret-123',
      );

      // Act
      await tester.tap(find.byKey(const ValueKey('auth-submit')));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byKey(const ValueKey('auth-email')), findsNothing);
      expect(find.text('You are signed in.'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(world.heard, isEmpty);
    });

    testWidgets(
      'should_keep_the_home_screen_when_back_is_pressed_as_login_ends',
      (tester) async {
        // Arrange
        final world = _World();
        final answer = Completer<Result<void, AppError>>();
        world.loginCommand.handler = (_) => answer.future;
        await _start(tester, world);
        await tester.tap(find.byTooltip('Account'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('auth-email')),
          'ana@hexablock.dev',
        );
        await tester.enterText(
          find.byKey(const ValueKey('auth-password')),
          'secret-123',
        );
        await tester.tap(find.byKey(const ValueKey('auth-submit')));
        await tester.pump();
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 50));

        // Act
        answer.complete(const Success(null));
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('auth-email')), findsNothing);
        expect(find.text('You are signed in.'), findsNothing);
      },
    );

    testWidgets(
      'should_hide_leaderboard_and_account_when_the_build_is_offline',
      (tester) async {
        // Arrange
        final world = _World(online: false);

        // Act
        await _start(tester, world);

        // Assert
        expect(find.byTooltip('Leaderboard'), findsNothing);
        expect(find.byTooltip('Account'), findsNothing);
        expect(find.byTooltip('Settings'), findsOneWidget);
      },
    );

    testWidgets('should_show_the_offline_note_when_the_build_is_offline', (
      tester,
    ) async {
      // Arrange
      final world = _World(online: false);
      await _start(tester, world);

      // Act
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('offline build'),
        100,
      );

      // Assert
      expect(find.textContaining('offline build'), findsOneWidget);
    });

    testWidgets('should_start_at_welcome_and_return_to_home_from_result', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world, enterHome: false);
      expect(find.byType(WelcomeScreen), findsOneWidget);

      // Act: enter home, play lines, win, and tap Back to home
      await tester.tap(find.text('Start playing'));
      await tester.pumpAndSettle();
      await _tapPlay(tester, 0);
      world.linesGame.emit(
        buildState(
          gameId: 'hexa-lines',
          outcome: GameOutcome.victory,
          result: Optional.of(buildResult(gameId: 'hexa-lines')),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to home'));
      await tester.pumpAndSettle();

      // Assert: returns to the variant menu (HomeScreen), not WelcomeScreen,
      // and HomeScreen has no back arrow back to WelcomeScreen
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('should_open_settings_from_level_select_app_bar', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world);
      await _tapPlay(tester, 1);

      // Act
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('should_show_unlock_alert_when_live_score_unlocks_a_theme', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      world.checkThemeUnlocks.handler = (command) async {
        if (command.score case Present(value: final points)
            when points >= 500) {
          return const Success(['neon']);
        }
        return const Success([]);
      };
      await _start(tester, world);
      await _tapPlay(tester, 0);

      // Act: cross 500 points mid-game in Hexa Lines
      world.linesGame.emit(
        buildState(gameId: 'hexa-lines', moves: 10, score: 520),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byKey(AlertLayer.celebrationKey), findsOneWidget);
      expect(
        find.text('Theme unlocked: Neon! You can now choose it in Settings.'),
        findsOneWidget,
      );
      expect(world.heard, contains(AlertLayer.celebrationSound));
    });

    testWidgets('should_open_login_register_and_settings_from_welcome_screen', (
      tester,
    ) async {
      // Arrange
      final world = _World();
      await _start(tester, world, enterHome: false);

      // Act & Assert: Settings
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);

      // Act & Assert: Register opens on registration mode (username field shown)
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('auth-username')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);

      // Act & Assert: Sign in opens on login mode (no username field)
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('auth-email')), findsOneWidget);
      expect(find.byKey(const ValueKey('auth-username')), findsNothing);
    });

    testWidgets(
      'should_hide_login_and_register_on_welcome_when_build_is_offline',
      (tester) async {
        // Arrange
        final world = _World(online: false);

        // Act
        await _start(tester, world, enterHome: false);

        // Assert
        expect(find.text('Start playing'), findsOneWidget);
        expect(find.text('Settings'), findsOneWidget);
        expect(find.text('Sign in'), findsNothing);
        expect(find.text('Register'), findsNothing);
      },
    );
  });
}
