import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/board_view.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_auth_gateway.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_boards.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_game_setups.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_game_view_model.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_leaderboard_gateway.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_level_catalog.dart';
import 'package:hexablock_app/adapters/presentation/fakes/fake_variant_catalog.dart';
import 'package:hexablock_app/adapters/presentation/fakes/in_memory_settings_store.dart';
import 'package:hexablock_app/adapters/presentation/fakes/silent_audio_control.dart';
import 'package:hexablock_app/adapters/presentation/game/game_screen_state.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_view_model.dart';
import 'package:hexablock_app/frameworks/app/app_dependencies.dart';
import 'package:hexablock_app/frameworks/app/hexablock_root.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';
import 'package:hexablock_app/frameworks/presentation/home/home_screen.dart';
import 'package:hexablock_app/frameworks/presentation/levels/level_select_screen.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/main.dart' show variantHints;
import 'package:material_ui/material_ui.dart';

import '../board_tap.dart';
import '../pump_screen.dart';

/// Two-cell games so one tap on (0, 0) ends them: level-based variants win
/// (the board fills), endless variants lose (move limit 1, a cell stays
/// empty).
FakeGameSetup _oneTapSetup({required bool wins}) => FakeGameSetup(
  board: BoardView([
    const CellView(q: 0, r: 0),
    CellView(q: 1, r: 0, color: wins ? 'red' : null),
  ]),
  tray: [
    fakePiece([(0, 0)], 'blue'),
  ],
  trayKind: TrayKind.pieces,
  hud: const [HudStatKind.level],
  moveLimit: 1,
  levelCount: 15,
);

const _levelBased = {'hexa-fit', 'hexa-sort'};

Future<void> _pumpApp(WidgetTester tester) async {
  setPhoneSurface(tester);
  tester.platformDispatcher.localesTestValue = [const Locale('es')];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  final dependencies = AppDependencies(
    catalog: fakeVariantCatalog(
      games: (variantId) => FakeGameViewModel(
        variantId: variantId,
        setup: _oneTapSetup(wins: _levelBased.contains(variantId)),
      ),
    ),
    levels: const FakeLevelCatalog(),
    settings: SettingsViewModel(
      store: InMemorySettingsStore(),
      audio: SilentAudioControl(),
    ),
    auth: const FakeAuthGateway(),
    leaderboard: const FakeLeaderboardGateway(),
    variantHints: variantHints,
  );
  await tester.pumpWidget(HexaBlockRoot(dependencies: dependencies));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _playButton(String title) => find.widgetWithText(FilledButton, title);

void main() {
  testWidgets(
    'should_reach_next_level_when_going_home_levels_game_victory_next',
    (tester) async {
      // Arrange
      await _pumpApp(tester);

      // Act
      await _tap(tester, _playButton('HEXA FIT'));
      final levelSelectShown = find
          .byType(LevelSelectScreen)
          .evaluate()
          .isNotEmpty;
      await _tap(tester, find.text('4'));
      await tapBoardCell(tester, 0, 0);
      final victoryShown = find.text('¡VICTORIA!').evaluate().isNotEmpty;
      await _tap(tester, find.text('Siguiente nivel'));

      // Assert
      expect(levelSelectShown, isTrue);
      expect(victoryShown, isTrue);
      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.text('NIVEL'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
    },
  );

  testWidgets('should_start_endless_game_directly_and_retry_after_defeat', (
    tester,
  ) async {
    // Arrange
    await _pumpApp(tester);

    // Act
    await _tap(tester, _playButton('HEXA LINES'));
    final levelSelectShown = find
        .byType(LevelSelectScreen)
        .evaluate()
        .isNotEmpty;
    await tapBoardCell(tester, 0, 0);
    final defeatShown = find.text('DERROTA').evaluate().isNotEmpty;
    await _tap(tester, find.text('Reintentar'));

    // Assert
    expect(levelSelectShown, isFalse);
    expect(defeatShown, isTrue);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('should_return_home_when_home_is_chosen_after_a_game', (
    tester,
  ) async {
    // Arrange
    await _pumpApp(tester);
    await _tap(tester, _playButton('HEXA MERGE'));
    await tapBoardCell(tester, 0, 0);

    // Act
    await _tap(tester, find.text('Volver al inicio'));

    // Assert
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(GameScreen), findsNothing);
  });

  testWidgets('should_leave_game_when_exit_is_chosen_in_pause_menu', (
    tester,
  ) async {
    // Arrange
    await _pumpApp(tester);
    await _tap(tester, _playButton('HEXA SORT'));
    await _tap(tester, find.text('1'));

    // Act
    await _tap(tester, find.byTooltip('Pausa'));
    await _tap(tester, find.text('Salir al menú'));

    // Assert
    expect(find.byType(LevelSelectScreen), findsOneWidget);
  });

  testWidgets('should_switch_language_live_when_english_is_picked', (
    tester,
  ) async {
    // Arrange
    await _pumpApp(tester);
    await _tap(tester, find.byTooltip('Ajustes'));

    // Act
    await _tap(tester, find.text('English'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.text('Place pieces and complete lines on 3 axes'),
      findsOneWidget,
    );
  });

  testWidgets('should_switch_theme_live_when_claro_and_oscuro_are_tapped', (
    tester,
  ) async {
    // Arrange
    await _pumpApp(tester);
    final homeBefore = tester.element(find.byType(HomeScreen));
    expect(Theme.of(homeBefore).extension<HexaTheme>(), HexaTheme.dark);
    expect(
      tester.widget<Text>(find.text('HexaBlock Suite')).style?.color,
      HexaTheme.dark.textPrimary,
    );

    // Act: switch to light mode
    await _tap(tester, find.byTooltip('Ajustes'));
    await _tap(tester, find.text('Claro'));

    // Assert: Settings updates immediately and Home updates too
    final settingsContext = tester.element(find.text('Claro'));
    expect(Theme.of(settingsContext).extension<HexaTheme>(), HexaTheme.light);
    expect(Theme.of(settingsContext).brightness, Brightness.light);

    await _tap(tester, find.byType(BackButton));
    final homeAfterLight = tester.element(find.byType(HomeScreen));
    expect(Theme.of(homeAfterLight).extension<HexaTheme>(), HexaTheme.light);
    expect(
      tester.widget<Text>(find.text('HexaBlock Suite')).style?.color,
      HexaTheme.light.textPrimary,
    );

    // Act: switch back to dark mode
    await _tap(tester, find.byTooltip('Ajustes'));
    await _tap(tester, find.text('Oscuro'));
    await _tap(tester, find.byType(BackButton));

    // Assert: back to dark mode with light text
    final homeAfterDark = tester.element(find.byType(HomeScreen));
    expect(Theme.of(homeAfterDark).extension<HexaTheme>(), HexaTheme.dark);
    expect(
      tester.widget<Text>(find.text('HexaBlock Suite')).style?.color,
      HexaTheme.dark.textPrimary,
    );
  });

  testWidgets('should_open_leaderboard_when_trophy_is_tapped', (tester) async {
    // Arrange
    await _pumpApp(tester);

    // Act
    await _tap(tester, find.byTooltip('Clasificación'));

    // Assert
    expect(find.widgetWithText(ChoiceChip, 'HEXA LINES'), findsOneWidget);
  });

  testWidgets('should_greet_user_on_home_when_sign_in_succeeds', (
    tester,
  ) async {
    // Arrange
    await _pumpApp(tester);
    await _tap(tester, find.byTooltip('Cuenta'));
    await tester.enterText(
      find.byKey(const ValueKey('auth-email')),
      'ana@hexablock.dev',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password')),
      'secret-123',
    );

    // Act
    await _tap(tester, find.byKey(const ValueKey('auth-submit')));

    // Assert
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('¡Hola, ana!'), findsOneWidget);
  });
}
