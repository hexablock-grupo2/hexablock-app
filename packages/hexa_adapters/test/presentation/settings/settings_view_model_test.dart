import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../../support/result_reading.dart';
import '../../support/scripted_command.dart';

/// The commands and the query of one settings screen.
final class _Rig {
  _Rig({
    UserSettings settings = const UserSettings.defaults(),
    Result<void, AppError> answer = const Success(null),
  }) : get = ScriptedCommand.answering(Success(settings)),
       language = ScriptedCommand.answering(answer),
       sound = ScriptedCommand.answering(answer),
       music = ScriptedCommand.answering(answer),
       soundVolume = ScriptedCommand.answering(answer),
       musicVolume = ScriptedCommand.answering(answer),
       track = ScriptedCommand.answering(answer),
       theme = ScriptedCommand.answering(answer),
       reset = ScriptedCommand.answering(answer);

  final ScriptedCommand<GetUserSettings, UserSettings> get;
  final ScriptedCommand<ChangeLanguage, void> language;
  final ScriptedCommand<SetSoundMuted, void> sound;
  final ScriptedCommand<SetMusicMuted, void> music;
  final ScriptedCommand<SetSoundVolume, void> soundVolume;
  final ScriptedCommand<SetMusicVolume, void> musicVolume;
  final ScriptedCommand<ChooseMusic, void> track;
  final ScriptedCommand<ChooseTheme, void> theme;
  final ScriptedCommand<ResetProgress, void> reset;

  SettingsViewModel viewModel({
    ICommandService<ResetProgress, void>? resetProgress,
    ICommandService<SetSoundMuted, void>? setSoundMuted,
  }) => SettingsViewModel(
    getSettings: get,
    changeLanguage: language,
    setSoundMuted: setSoundMuted ?? sound,
    setMusicMuted: music,
    setSoundVolume: soundVolume,
    setMusicVolume: musicVolume,
    chooseMusic: track,
    chooseTheme: theme,
    resetProgress: resetProgress ?? reset,
    supportedLanguages: const ['es', 'en'],
    musicTracks: const ['guitar', 'piano'],
    themes: const ['default', 'paper'],
  );
}

/// A reset that does not answer until the test completes it, so an action
/// stays in flight.
final class _PendingReset implements ICommandService<ResetProgress, void> {
  final Completer<Result<void, AppError>> answer = Completer();
  int calls = 0;

  @override
  Future<Result<void, AppError>> execute(ResetProgress command) {
    calls++;
    return answer.future;
  }
}

/// A mute command whose answers the test gives one by one.
final class _PendingMute implements ICommandService<SetSoundMuted, void> {
  final List<Completer<Result<void, AppError>>> answers = [];
  final List<bool> muted = [];

  @override
  Future<Result<void, AppError>> execute(SetSoundMuted command) {
    muted.add(command.muted);
    answers.add(Completer());
    return answers.last.future;
  }
}

/// Lets every pending event run, without waiting for real time.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('SettingsViewModel', () {
    test('should_start_with_defaults_when_nothing_is_loaded', () {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      final view = viewModel.state;

      // Assert
      expect(view, SettingsView.defaults);
    });

    test('should_show_saved_settings_when_loaded', () async {
      // Arrange
      final viewModel = _Rig(
        settings: const UserSettings(
          language: Optional.of('en'),
          soundMuted: true,
          musicMuted: false,
        ),
      ).viewModel();

      // Act
      final view = valueOf(await viewModel.load());

      // Assert
      expect(view.language, const Optional.of('en'));
      expect(view.soundMuted, isTrue);
      expect(view.musicMuted, isFalse);
      expect(viewModel.state, view);
    });

    test('should_fail_and_keep_state_when_settings_cannot_be_read', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = SettingsViewModel(
        getSettings: ScriptedCommand.answering(
          const Failure(AdapterErrors.unreadableData),
        ),
        changeLanguage: rig.language,
        setSoundMuted: rig.sound,
        setMusicMuted: rig.music,
        setSoundVolume: rig.soundVolume,
        setMusicVolume: rig.musicVolume,
        chooseMusic: rig.track,
        chooseTheme: rig.theme,
        resetProgress: rig.reset,
        supportedLanguages: const ['es', 'en'],
        musicTracks: const ['guitar'],
        themes: const ['default'],
      );

      // Act
      final result = await viewModel.load();

      // Assert
      expect(errorOf(result), AdapterErrors.unreadableData);
      expect(viewModel.state, SettingsView.defaults);
    });

    test('should_change_language_when_it_is_supported', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      final result = await viewModel.changeLanguage(const Optional.of('es'));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.language.requests.single.language, const Optional.of('es'));
      expect(viewModel.state.language, const Optional.of('es'));
    });

    test('should_follow_device_language_when_language_is_empty', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();
      await viewModel.changeLanguage(const Optional.of('en'));

      // Act
      final result = await viewModel.changeLanguage(const Optional.empty());

      // Assert
      expect(result.isSuccess, isTrue);
      expect(viewModel.state.language.isPresent, isFalse);
    });

    test(
      'should_fail_without_calling_use_case_when_language_is_unsupported',
      () async {
        // Arrange
        final rig = _Rig();
        final viewModel = rig.viewModel();

        // Act
        final result = await viewModel.changeLanguage(const Optional.of('xx'));

        // Assert
        expect(errorOf(result), PresentationErrors.unsupportedLanguage);
        expect(rig.language.calls, 0);
        expect(viewModel.state.language.isPresent, isFalse);
      },
    );

    test('should_keep_language_when_use_case_fails', () async {
      // Arrange
      final viewModel = _Rig(
        answer: const Failure(AppError.storageUnavailable()),
      ).viewModel();

      // Act
      final result = await viewModel.changeLanguage(const Optional.of('en'));

      // Assert
      expect(errorOf(result), const AppError.storageUnavailable());
      expect(viewModel.state.language.isPresent, isFalse);
    });

    test('should_mute_sound_only_when_sound_is_muted', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      await viewModel.setSoundMuted(true);

      // Assert
      expect(rig.sound.requests.single.muted, isTrue);
      expect(viewModel.state.soundMuted, isTrue);
      expect(viewModel.state.musicMuted, isFalse);
    });

    test('should_mute_music_only_when_music_is_muted', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      await viewModel.setMusicMuted(true);

      // Assert
      expect(rig.music.requests.single.muted, isTrue);
      expect(viewModel.state.musicMuted, isTrue);
      expect(viewModel.state.soundMuted, isFalse);
    });

    test('should_keep_mute_switch_when_use_case_fails', () async {
      // Arrange
      final viewModel = _Rig(
        answer: const Failure(AppError.storageUnavailable()),
      ).viewModel();

      // Act
      final result = await viewModel.setSoundMuted(true);

      // Assert
      expect(result.isSuccess, isFalse);
      expect(viewModel.state.soundMuted, isFalse);
    });

    test('should_notify_listeners_when_a_setting_changes', () async {
      // Arrange
      final viewModel = _Rig().viewModel();
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      // Act
      await viewModel.setMusicMuted(true);

      // Assert
      expect(notifications, 1);
    });

    test('should_offer_the_given_languages_when_languages_are_listed', () {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      final languages = viewModel.supportedLanguages;

      // Assert
      expect(languages, ['es', 'en']);
    });

    test('should_accept_language_when_the_constructor_lists_it', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = SettingsViewModel(
        getSettings: rig.get,
        changeLanguage: rig.language,
        setSoundMuted: rig.sound,
        setMusicMuted: rig.music,
        setSoundVolume: rig.soundVolume,
        setMusicVolume: rig.musicVolume,
        chooseMusic: rig.track,
        chooseTheme: rig.theme,
        resetProgress: rig.reset,
        supportedLanguages: const ['fr'],
        musicTracks: const ['guitar'],
        themes: const ['default'],
      );

      // Act
      final french = await viewModel.changeLanguage(const Optional.of('fr'));
      final spanish = await viewModel.changeLanguage(const Optional.of('es'));

      // Assert
      expect(french.isSuccess, isTrue);
      expect(errorOf(spanish), PresentationErrors.unsupportedLanguage);
    });

    test('should_show_the_saved_volumes_and_track_when_loaded', () async {
      // Arrange
      final viewModel = _Rig(
        settings: const UserSettings.defaults()
            .withSoundVolume(30)
            .withMusicVolume(0)
            .withMusicTrack('piano'),
      ).viewModel();

      // Act
      final view = valueOf(await viewModel.load());

      // Assert
      expect(view.soundVolume, 30);
      expect(view.musicVolume, 0);
      expect(view.musicTrack, 'piano');
    });

    test('should_set_the_sound_volume_only_when_it_is_changed', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      final result = await viewModel.setSoundVolume(40);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.soundVolume.requests.single.volume, 40);
      expect(viewModel.state.soundVolume, 40);
      expect(viewModel.state.musicVolume, 70);
      expect(rig.musicVolume.calls, 0);
    });

    test('should_set_the_music_volume_only_when_it_is_changed', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      final result = await viewModel.setMusicVolume(20);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.musicVolume.requests.single.volume, 20);
      expect(viewModel.state.musicVolume, 20);
      expect(viewModel.state.soundVolume, 100);
    });

    test('should_choose_the_track_when_one_is_picked', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      final result = await viewModel.chooseMusic('piano');

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.track.requests.single.track, 'piano');
      expect(viewModel.state.musicTrack, 'piano');
    });

    test('should_go_back_to_the_saved_volume_when_saving_fails', () async {
      // Arrange
      final viewModel = _Rig(
        answer: const Failure(AppError.storageUnavailable()),
      ).viewModel();

      // Act
      final result = await viewModel.setMusicVolume(10);

      // Assert
      expect(result.isSuccess, isFalse);
      expect(viewModel.state.musicVolume, 70);
    });

    test('should_end_as_the_last_value_when_a_slider_is_dragged', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      final results = await Future.wait([
        viewModel.setSoundVolume(10),
        viewModel.setSoundVolume(50),
        viewModel.setSoundVolume(90),
      ]);

      // Assert
      expect(results.every((result) => result.isSuccess), isTrue);
      expect(rig.soundVolume.requests.map((request) => request.volume), [
        10,
        50,
        90,
      ]);
      expect(viewModel.state.soundVolume, 90);
    });

    test('should_offer_the_given_tracks_when_tracks_are_listed', () {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      final tracks = viewModel.musicTracks;

      // Assert
      expect(tracks, ['guitar', 'piano']);
    });

    test('should_show_the_saved_theme_when_loaded', () async {
      // Arrange
      final viewModel = _Rig(
        settings: const UserSettings.defaults().withTheme('paper'),
      ).viewModel();

      // Act
      final view = valueOf(await viewModel.load());

      // Assert
      expect(view.theme, 'paper');
    });

    test('should_show_the_theme_when_one_is_chosen', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      // Act
      final result = await viewModel.chooseTheme('paper');

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.theme.requests.single.theme, 'paper');
      expect(viewModel.state, SettingsView.defaults.withTheme('paper'));
      expect(notifications, 1);
    });

    test('should_keep_the_theme_when_saving_fails', () async {
      // Arrange
      final viewModel = _Rig(
        answer: const Failure(AppError.storageUnavailable()),
      ).viewModel();

      // Act
      final result = await viewModel.chooseTheme('paper');

      // Assert
      expect(errorOf(result), const AppError.storageUnavailable());
      expect(viewModel.state.theme, 'default');
    });

    test('should_offer_the_given_themes_when_themes_are_listed', () {
      // Arrange
      final viewModel = _Rig().viewModel();

      // Act
      final themes = viewModel.themes;

      // Assert
      expect(themes, ['default', 'paper']);
    });

    test('should_reset_the_progress_of_that_game_when_reset_works', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      final result = await viewModel.resetProgress(const GameId('hexa-fit'));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.reset.requests.single.gameId, const GameId('hexa-fit'));
    });

    test('should_keep_settings_when_reset_works', () async {
      // Arrange
      final viewModel = _Rig().viewModel();
      await viewModel.setSoundMuted(true);

      // Act
      await viewModel.resetProgress(const GameId('hexa-fit'));

      // Assert
      expect(viewModel.state.soundMuted, isTrue);
    });

    test('should_answer_the_failure_when_reset_fails', () async {
      // Arrange
      final viewModel = _Rig(
        answer: const Failure(AppError.storageUnavailable()),
      ).viewModel();

      // Act
      final result = await viewModel.resetProgress(const GameId('hexa-fit'));

      // Assert
      expect(errorOf(result), const AppError.storageUnavailable());
    });

    test('should_answer_busy_when_another_action_is_in_flight', () async {
      // Arrange
      final rig = _Rig();
      final pending = _PendingReset();
      final viewModel = rig.viewModel(resetProgress: pending);
      final first = viewModel.resetProgress(const GameId('hexa-fit'));

      // Act
      final second = await viewModel.resetProgress(const GameId('hexa-lines'));
      final sound = await viewModel.setSoundMuted(true);

      // Assert
      expect(errorOf(second), PresentationErrors.busy);
      expect(errorOf(sound), PresentationErrors.busy);
      expect(pending.calls, 1);
      expect(rig.sound.calls, 0);
      pending.answer.complete(const Success(null));
      expect((await first).isSuccess, isTrue);
    });

    test('should_move_the_switch_at_once_when_it_is_tapped', () async {
      // Arrange
      final pending = _PendingMute();
      final viewModel = _Rig().viewModel(setSoundMuted: pending);

      // Act
      final tap = viewModel.setSoundMuted(true);
      final shown = viewModel.state.soundMuted;

      // Assert
      expect(shown, isTrue);
      await _settle();
      pending.answers.single.complete(const Success(null));
      expect((await tap).isSuccess, isTrue);
    });

    test('should_end_as_the_last_tap_when_mute_is_tapped_twice', () async {
      // Arrange
      final pending = _PendingMute();
      final viewModel = _Rig().viewModel(setSoundMuted: pending);
      final first = viewModel.setSoundMuted(!viewModel.state.soundMuted);
      final second = viewModel.setSoundMuted(!viewModel.state.soundMuted);
      await _settle();
      final runningAtOnce = pending.answers.length;

      // Act
      pending.answers[0].complete(const Success(null));
      await _settle();
      pending.answers[1].complete(const Success(null));
      final results = [await first, await second];

      // Assert
      expect(results.every((result) => result.isSuccess), isTrue);
      expect(runningAtOnce, 1);
      expect(pending.muted, [true, false]);
      expect(viewModel.state.soundMuted, isFalse);
    });

    test('should_keep_the_last_tap_when_the_first_one_fails', () async {
      // Arrange
      final viewModel = _Rig().viewModel(
        setSoundMuted: ScriptedCommand([
          const Failure<void, AppError>(AppError.storageUnavailable()),
          const Success<void, AppError>(null),
        ]),
      );

      // Act
      final first = viewModel.setSoundMuted(false);
      final second = viewModel.setSoundMuted(true);

      // Assert
      expect((await first).isSuccess, isFalse);
      expect((await second).isSuccess, isTrue);
      expect(viewModel.state.soundMuted, isTrue);
    });

    test('should_go_back_to_what_is_saved_when_the_last_tap_fails', () async {
      // Arrange
      final viewModel = _Rig().viewModel(
        setSoundMuted: ScriptedCommand([
          const Success<void, AppError>(null),
          const Failure<void, AppError>(AppError.storageUnavailable()),
        ]),
      );

      // Act
      final first = viewModel.setSoundMuted(true);
      final second = viewModel.setSoundMuted(false);

      // Assert
      expect((await first).isSuccess, isTrue);
      expect((await second).isSuccess, isFalse);
      expect(viewModel.state.soundMuted, isTrue);
    });

    test('should_apply_both_switches_when_they_are_tapped_together', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();

      // Act
      final results = await Future.wait([
        viewModel.setSoundMuted(true),
        viewModel.setMusicMuted(true),
      ]);

      // Assert
      expect(results.every((result) => result.isSuccess), isTrue);
      expect(viewModel.state.soundMuted, isTrue);
      expect(viewModel.state.musicMuted, isTrue);
    });

    test('should_answer_busy_when_a_mute_is_in_flight', () async {
      // Arrange
      final rig = _Rig();
      final pending = _PendingMute();
      final viewModel = rig.viewModel(setSoundMuted: pending);
      final tap = viewModel.setSoundMuted(true);

      // Act
      final reset = await viewModel.resetProgress(const GameId('hexa-fit'));

      // Assert
      expect(errorOf(reset), PresentationErrors.busy);
      expect(rig.reset.calls, 0);
      pending.answers.single.complete(const Success(null));
      expect((await tap).isSuccess, isTrue);
    });

    test('should_accept_a_new_action_when_a_command_throws', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel(
        resetProgress: ScriptedCommand.throwing(StateError('broken')),
      );
      await expectLater(
        viewModel.resetProgress(const GameId('hexa-fit')),
        throwsStateError,
      );

      // Act
      final result = await viewModel.setSoundMuted(true);

      // Assert
      expect(result.isSuccess, isTrue);
    });

    test('should_move_the_switch_back_when_a_mute_throws', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel(
        setSoundMuted: ScriptedCommand.throwing(StateError('broken')),
      );

      // Act
      final tap = viewModel.setSoundMuted(true);

      // Assert
      await expectLater(tap, throwsStateError);
      expect(viewModel.state.soundMuted, isFalse);
      expect(
        (await viewModel.resetProgress(const GameId('hexa-fit'))).isSuccess,
        isTrue,
      );
    });

    test('should_accept_a_new_action_when_the_last_one_finished', () async {
      // Arrange
      final rig = _Rig();
      final viewModel = rig.viewModel();
      await viewModel.resetProgress(const GameId('hexa-fit'));

      // Act
      final result = await viewModel.resetProgress(const GameId('hexa-lines'));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.reset.calls, 2);
    });
  });

  group('theme unlocks', () {
    test('should_load_available_themes_when_query_is_provided', () async {
      // Arrange
      final rig = _Rig();
      final query =
          ScriptedCommand<
            GetAvailableThemes,
            List<ThemeAvailability>
          >.answering(
            const Success([
              ThemeAvailability(themeId: 'default', unlocked: true),
              ThemeAvailability(
                themeId: 'paper',
                unlocked: false,
                rule: Optional.of(
                  ThemeUnlockRule(
                    themeId: 'paper',
                    gameId: GameId('hexa-fit'),
                    requirement: ThemeUnlockRequirement.levelsCompleted(8),
                  ),
                ),
                currentProgress: 3,
                targetProgress: 8,
              ),
            ]),
          );
      final viewModel = SettingsViewModel(
        getSettings: rig.get,
        changeLanguage: rig.language,
        setSoundMuted: rig.sound,
        setMusicMuted: rig.music,
        setSoundVolume: rig.soundVolume,
        setMusicVolume: rig.musicVolume,
        chooseMusic: rig.track,
        chooseTheme: rig.theme,
        resetProgress: rig.reset,
        supportedLanguages: const ['es', 'en'],
        musicTracks: const ['guitar', 'piano'],
        themes: const ['default', 'paper'],
        getAvailableThemes: Optional.of(query),
      );

      // Act
      final loaded = valueOf(await viewModel.load());

      // Assert
      expect(loaded.availableThemes, hasLength(2));
      expect(loaded.availableThemes[0].unlocked, isTrue);
      expect(loaded.availableThemes[1].unlocked, isFalse);
      expect(loaded.availableThemes[1].currentProgress, 3);
      expect(loaded.availableThemes[1].targetProgress, 8);
    });

    test('should_refuse_locked_theme_when_player_tries_to_choose_it', () async {
      // Arrange
      final rig = _Rig();
      final query =
          ScriptedCommand<
            GetAvailableThemes,
            List<ThemeAvailability>
          >.answering(
            const Success([
              ThemeAvailability(themeId: 'default', unlocked: true),
              ThemeAvailability(themeId: 'paper', unlocked: false),
            ]),
          );
      final viewModel = SettingsViewModel(
        getSettings: rig.get,
        changeLanguage: rig.language,
        setSoundMuted: rig.sound,
        setMusicMuted: rig.music,
        setSoundVolume: rig.soundVolume,
        setMusicVolume: rig.musicVolume,
        chooseMusic: rig.track,
        chooseTheme: rig.theme,
        resetProgress: rig.reset,
        supportedLanguages: const ['es', 'en'],
        musicTracks: const ['guitar', 'piano'],
        themes: const ['default', 'paper'],
        getAvailableThemes: Optional.of(query),
      );
      await viewModel.load();

      // Act
      final result = await viewModel.chooseTheme('paper');

      // Assert
      expect(errorOf(result), PresentationErrors.themeLocked);
      expect(rig.theme.calls, 0);
      expect(viewModel.state.theme, 'default');
    });

    test('should_refresh_theme_availability_when_requested', () async {
      // Arrange
      final rig = _Rig();
      var unlocked = false;
      final query = _DynamicThemesQuery(
        () => [
          const ThemeAvailability(themeId: 'default', unlocked: true),
          ThemeAvailability(themeId: 'paper', unlocked: unlocked),
        ],
      );
      final viewModel = SettingsViewModel(
        getSettings: rig.get,
        changeLanguage: rig.language,
        setSoundMuted: rig.sound,
        setMusicMuted: rig.music,
        setSoundVolume: rig.soundVolume,
        setMusicVolume: rig.musicVolume,
        chooseMusic: rig.track,
        chooseTheme: rig.theme,
        resetProgress: rig.reset,
        supportedLanguages: const ['es', 'en'],
        musicTracks: const ['guitar', 'piano'],
        themes: const ['default', 'paper'],
        getAvailableThemes: Optional.of(query),
      );
      await viewModel.load();
      unlocked = true;

      // Act
      final refreshed = valueOf(await viewModel.refreshThemes());

      // Assert
      expect(refreshed[1].unlocked, isTrue);
      expect(viewModel.state.availableThemes[1].unlocked, isTrue);
    });
  });
}

final class _DynamicThemesQuery
    implements IQueryService<GetAvailableThemes, List<ThemeAvailability>> {
  _DynamicThemesQuery(this._build);

  final List<ThemeAvailability> Function() _build;

  @override
  Future<Result<List<ThemeAvailability>, AppError>> execute(
    GetAvailableThemes query,
  ) async => Success(_build());
}
