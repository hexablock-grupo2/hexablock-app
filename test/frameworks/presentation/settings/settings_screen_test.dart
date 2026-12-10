import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/game_fakes.dart';
import '../../../support/pump_screen.dart';
import '../../../support/stub_services.dart';

class _Setup {
  _Setup({
    UserSettings settings = const UserSettings.defaults(),
    List<String> languages = const ['es', 'en'],
  }) : get = StubQuery<GetUserSettings, UserSettings>.success(settings),
       language = StubCommand<ChangeLanguage, void>.success(null),
       sound = StubCommand<SetSoundMuted, void>.success(null),
       music = StubCommand<SetMusicMuted, void>.success(null),
       reset = StubCommand<ResetProgress, void>.success(null) {
    viewModel = SettingsViewModel(
      getSettings: get,
      changeLanguage: language,
      setSoundMuted: sound,
      setMusicMuted: music,
      resetProgress: reset,
      supportedLanguages: languages,
    );
  }

  final StubQuery<GetUserSettings, UserSettings> get;
  final StubCommand<ChangeLanguage, void> language;
  final StubCommand<SetSoundMuted, void> sound;
  final StubCommand<SetMusicMuted, void> music;
  final StubCommand<ResetProgress, void> reset;
  late final SettingsViewModel viewModel;

  final VariantCatalog catalog = catalogOf([
    FakeVariant('hexa-lines'),
    FakeVariant('hexa-fit', hasLevels: true),
    FakeVariant('hexa-sort', hasLevels: true),
    FakeVariant('hexa-merge'),
  ]);

  Widget screen({bool offline = false}) => SettingsScreen(
    viewModel: viewModel,
    catalog: catalog,
    offlineBuild: offline,
  );
}

bool _selected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

void main() {
  testWidgets('should_keep_the_last_button_free_when_android_shows_its_bar', (
    tester,
  ) async {
    // Arrange
    showSystemBar(tester);
    await pumpScreen(tester, _Setup().screen());

    // Act
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();

    // Assert
    final bottom = tester.getRect(find.byType(OutlinedButton).last).bottom;
    expect(bottom, lessThanOrEqualTo(smallPhone.height - systemBarHeight));
  });

  group('language', () {
    testWidgets('should_offer_automatic_and_every_supported_language', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.widgetWithText(ChoiceChip, 'Automatic'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Español'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'English'), findsOneWidget);
    });

    testWidgets('should_mark_automatic_when_no_language_was_chosen', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(_selected(tester, 'Automatic'), isTrue);
      expect(_selected(tester, 'English'), isFalse);
    });

    testWidgets('should_mark_the_saved_language_when_one_was_chosen', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup(
        settings: const UserSettings(
          language: Optional.of('es'),
          soundMuted: false,
          musicMuted: false,
        ),
      );

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(_selected(tester, 'Español'), isTrue);
      expect(_selected(tester, 'Automatic'), isFalse);
    });

    testWidgets('should_change_the_language_when_a_language_is_tapped', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());

      // Act
      await tester.tap(find.widgetWithText(ChoiceChip, 'Español'));
      await tester.pumpAndSettle();

      // Assert
      expect(setup.language.calls.single.language, const Optional.of('es'));
      expect(_selected(tester, 'Español'), isTrue);
    });

    testWidgets('should_follow_the_device_when_automatic_is_tapped', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup(
        settings: const UserSettings(
          language: Optional.of('en'),
          soundMuted: false,
          musicMuted: false,
        ),
      );
      await pumpScreen(tester, setup.screen());

      // Act
      await tester.tap(find.widgetWithText(ChoiceChip, 'Automatic'));
      await tester.pumpAndSettle();

      // Assert
      expect(setup.language.calls.single.language, const Optional.empty());
    });

    testWidgets('should_show_the_key_when_a_language_has_no_name', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup(languages: const ['es', 'en', 'fr']);

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.text('language.fr'), findsOneWidget);
    });

    testWidgets('should_show_the_error_when_the_language_cannot_be_saved', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.language.handler = (_) async =>
          const Failure(AppError.storageUnavailable());
      await pumpScreen(tester, setup.screen());

      // Act
      await tester.tap(find.widgetWithText(ChoiceChip, 'English'));
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.text(
          'The device could not save the data. Free some space and try again.',
        ),
        findsOneWidget,
      );
      expect(_selected(tester, 'English'), isFalse);
    });
  });

  group('sound', () {
    testWidgets('should_show_the_switches_as_the_settings_say', (tester) async {
      // Arrange
      final setup = _Setup(
        settings: const UserSettings(
          language: Optional.empty(),
          soundMuted: true,
          musicMuted: false,
        ),
      );

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      final switches = tester
          .widgetList<SwitchListTile>(find.byType(SwitchListTile))
          .map((tile) => tile.value)
          .toList();
      expect(switches, [true, false]);
    });

    testWidgets('should_mute_the_sound_when_the_sound_switch_is_tapped', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());

      // Act
      await tester.tap(find.text('Mute sound effects'));
      await tester.pumpAndSettle();

      // Assert
      expect(setup.sound.calls.single.muted, isTrue);
      expect(setup.music.calls, isEmpty);
    });

    testWidgets('should_mute_the_music_when_the_music_switch_is_tapped', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());

      // Act
      await tester.tap(find.text('Mute music'));
      await tester.pumpAndSettle();

      // Assert
      expect(setup.music.calls.single.muted, isTrue);
      expect(setup.sound.calls, isEmpty);
    });
  });

  group('reset progress', () {
    testWidgets('should_offer_a_reset_for_every_game_of_the_catalog', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen(), size: const Size(360, 900));

      // Assert
      expect(find.text('Reset progress on this device'), findsOneWidget);
      expect(find.text('Reset'), findsNWidgets(4));
      expect(find.text('HEXA LINES'), findsOneWidget);
      expect(find.text('HEXA MERGE'), findsOneWidget);
    });

    testWidgets('should_say_the_account_progress_returns_when_logged_in', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(
        find.text(
          "If you are logged in, the next sync brings your account's "
          'progress back.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('should_ask_for_confirmation_when_reset_is_tapped', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());

      // Act
      await tester.tap(find.text('Reset').at(1));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Reset HEXA FIT?'), findsOneWidget);
      expect(
        find.textContaining("the next sync brings your account's progress"),
        findsWidgets,
      );
      expect(setup.reset.calls, isEmpty);
    });

    testWidgets('should_reset_nothing_when_the_confirmation_is_cancelled', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      await tester.tap(find.text('Reset').at(1));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Assert
      expect(setup.reset.calls, isEmpty);
      expect(find.text('Reset HEXA FIT?'), findsNothing);
    });

    testWidgets('should_reset_that_game_when_the_confirmation_is_accepted', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      await pumpScreen(tester, setup.screen());
      await tester.tap(find.text('Reset').at(2));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Reset'),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(setup.reset.calls.single.gameId, const GameId('hexa-sort'));
      expect(find.text('Progress reset.'), findsOneWidget);
    });

    testWidgets('should_show_the_error_when_the_reset_fails', (tester) async {
      // Arrange
      final setup = _Setup();
      setup.reset.handler = (_) async =>
          const Failure(AppError.storageUnavailable());
      await pumpScreen(tester, setup.screen());
      await tester.tap(find.text('Reset').first);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Reset'),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.text(
          'The device could not save the data. Free some space and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Progress reset.'), findsNothing);
    });
  });

  group('offline build', () {
    testWidgets('should_show_the_offline_note_when_the_build_has_no_server', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen(offline: true));
      await tester.scrollUntilVisible(
        find.textContaining('offline build'),
        100,
      );

      // Assert
      expect(
        find.text(
          'This is an offline build: your progress stays on this device.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('should_hide_the_offline_note_when_the_build_has_a_server', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      expect(find.textContaining('offline build'), findsNothing);
    });
  });

  group('states', () {
    testWidgets('should_show_a_spinner_when_settings_are_loading', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      final gate = Completer<Result<UserSettings, AppError>>();
      setup.get.handler = (_) => gate.future;

      // Act
      await pumpScreen(tester, setup.screen(), settle: false);

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      gate.complete(const Success(UserSettings.defaults()));
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('should_show_the_error_and_retry_when_settings_fail_to_load', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();
      setup.get.handler = (_) async =>
          const Failure(AdapterErrors.unreadableData);
      await pumpScreen(tester, setup.screen());
      setup.get.handler = (_) async => const Success(UserSettings.defaults());

      // Act
      final errorShown = find
          .text('The saved data could not be read.')
          .evaluate()
          .isNotEmpty;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      // Assert
      expect(errorShown, isTrue);
      expect(find.text('Mute music'), findsOneWidget);
    });
  });

  group('languages and layout', () {
    testWidgets('should_show_spanish_texts_when_the_language_is_spanish', (
      tester,
    ) async {
      // Arrange
      final setup = _Setup();

      // Act
      await pumpScreen(
        tester,
        setup.screen(),
        locale: const Locale('es'),
        size: const Size(360, 900),
      );

      // Assert
      expect(find.text('IDIOMA'), findsOneWidget);
      expect(find.text('Silenciar música'), findsOneWidget);
      expect(
        find.text('Borrar el progreso de este dispositivo'),
        findsOneWidget,
      );
      expect(find.text('Borrar'), findsNWidgets(4));
    });

    for (final locale in const [Locale('en'), Locale('es')]) {
      testWidgets(
        'should_not_overflow_when_settings_are_shown_in_${locale.languageCode}',
        (tester) async {
          // Arrange
          final setup = _Setup();

          // Act
          await pumpScreen(tester, setup.screen(offline: true), locale: locale);
          await tester.drag(find.byType(ListView), const Offset(0, -600));
          await tester.pumpAndSettle();

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('should_meet_the_touch_target_size_when_settings_are_shown', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final setup = _Setup();

      // Act
      await pumpScreen(tester, setup.screen());

      // Assert
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  });
}
