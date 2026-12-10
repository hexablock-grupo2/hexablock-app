import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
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
       music = ScriptedCommand.answering(answer);

  final ScriptedCommand<GetUserSettings, UserSettings> get;
  final ScriptedCommand<ChangeLanguage, void> language;
  final ScriptedCommand<SetSoundMuted, void> sound;
  final ScriptedCommand<SetMusicMuted, void> music;

  SettingsViewModel viewModel() => SettingsViewModel(
    getSettings: get,
    changeLanguage: language,
    setSoundMuted: sound,
    setMusicMuted: music,
    supportedLanguages: const ['es', 'en'],
  );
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
        supportedLanguages: const ['fr'],
      );

      // Act
      final french = await viewModel.changeLanguage(const Optional.of('fr'));
      final spanish = await viewModel.changeLanguage(const Optional.of('es'));

      // Assert
      expect(french.isSuccess, isTrue);
      expect(errorOf(spanish), PresentationErrors.unsupportedLanguage);
    });
  });
}
