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
       reset = ScriptedCommand.answering(answer);

  final ScriptedCommand<GetUserSettings, UserSettings> get;
  final ScriptedCommand<ChangeLanguage, void> language;
  final ScriptedCommand<SetSoundMuted, void> sound;
  final ScriptedCommand<SetMusicMuted, void> music;
  final ScriptedCommand<ResetProgress, void> reset;

  SettingsViewModel viewModel({
    ICommandService<ResetProgress, void>? resetProgress,
  }) => SettingsViewModel(
    getSettings: get,
    changeLanguage: language,
    setSoundMuted: sound,
    setMusicMuted: music,
    resetProgress: resetProgress ?? reset,
    supportedLanguages: const ['es', 'en'],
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
        resetProgress: rig.reset,
        supportedLanguages: const ['es', 'en'],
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
        resetProgress: rig.reset,
        supportedLanguages: const ['fr'],
      );

      // Act
      final french = await viewModel.changeLanguage(const Optional.of('fr'));
      final spanish = await viewModel.changeLanguage(const Optional.of('es'));

      // Assert
      expect(french.isSuccess, isTrue);
      expect(errorOf(spanish), PresentationErrors.unsupportedLanguage);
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
}
