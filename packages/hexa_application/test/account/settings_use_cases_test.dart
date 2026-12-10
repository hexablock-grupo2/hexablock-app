import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

import '../support/fake_server_ports.dart';
import '../support/result_reading.dart';

void main() {
  const storageDown = AppError.storageUnavailable();

  late InMemorySettingsRepository settings;
  late SpyAudioControl audio;

  setUp(() {
    settings = InMemorySettingsRepository();
    audio = SpyAudioControl();
  });

  group('SetSoundMutedUseCase', () {
    test('should_save_then_apply_when_sound_is_muted', () async {
      // Arrange
      final useCase = SetSoundMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundMuted(true));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.soundMuted, isTrue);
      expect(audio.soundMuted, isTrue);
    });

    test('should_not_apply_when_saving_fails', () async {
      // Arrange
      settings.saveFailure = storageDown;
      final useCase = SetSoundMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundMuted(true));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.soundMuted, isNull);
      expect(settings.settings.soundMuted, isFalse);
    });

    test('should_not_apply_when_settings_cannot_be_read', () async {
      // Arrange
      settings.loadFailure = storageDown;
      final useCase = SetSoundMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundMuted(true));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.soundMuted, isNull);
    });

    test('should_keep_music_setting_when_sound_is_muted', () async {
      // Arrange
      settings.settings = const UserSettings.defaults().withMusicMuted(true);
      final useCase = SetSoundMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundMuted(true));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.musicMuted, isTrue);
      expect(audio.musicMuted, isNull);
    });

    test('should_unmute_when_sound_was_muted', () async {
      // Arrange
      settings.settings = const UserSettings.defaults().withSoundMuted(true);
      final useCase = SetSoundMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetSoundMuted(false));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.soundMuted, isFalse);
      expect(audio.soundMuted, isFalse);
    });
  });

  group('SetMusicMutedUseCase', () {
    test(
      'should_mute_music_without_touching_sound_when_music_is_muted',
      () async {
        // Arrange
        final useCase = SetMusicMutedUseCase(settings, audio);

        // Act
        final result = await useCase.execute(const SetMusicMuted(true));

        // Assert
        expect(result.isSuccess, isTrue);
        expect(settings.settings.musicMuted, isTrue);
        expect(settings.settings.soundMuted, isFalse);
        expect(audio.musicMuted, isTrue);
        expect(audio.soundMuted, isNull);
      },
    );

    test('should_not_apply_when_saving_fails', () async {
      // Arrange
      settings.saveFailure = storageDown;
      final useCase = SetMusicMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetMusicMuted(true));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.musicMuted, isNull);
    });

    test('should_not_apply_when_settings_cannot_be_read', () async {
      // Arrange
      settings.loadFailure = storageDown;
      final useCase = SetMusicMutedUseCase(settings, audio);

      // Act
      final result = await useCase.execute(const SetMusicMuted(true));

      // Assert
      expect(errorOf(result), storageDown);
      expect(audio.musicMuted, isNull);
    });
  });

  group('ChangeLanguageUseCase', () {
    test('should_save_language_when_player_chooses_one', () async {
      // Arrange
      final useCase = ChangeLanguageUseCase(settings);

      // Act
      final result = await useCase.execute(
        const ChangeLanguage(Optional.of('es')),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.language, const Optional.of('es'));
    });

    test('should_follow_the_device_when_language_is_cleared', () async {
      // Arrange
      settings.settings = const UserSettings.defaults().withLanguage(
        const Optional.of('en'),
      );
      final useCase = ChangeLanguageUseCase(settings);

      // Act
      final result = await useCase.execute(
        const ChangeLanguage(Optional.empty()),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.language, const Optional<String>.empty());
    });

    test('should_keep_mute_settings_when_language_changes', () async {
      // Arrange
      settings.settings = const UserSettings.defaults().withSoundMuted(true);
      final useCase = ChangeLanguageUseCase(settings);

      // Act
      final result = await useCase.execute(
        const ChangeLanguage(Optional.of('en')),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(settings.settings.soundMuted, isTrue);
    });

    test('should_fail_when_language_cannot_be_saved', () async {
      // Arrange
      settings.saveFailure = storageDown;
      final useCase = ChangeLanguageUseCase(settings);

      // Act
      final result = await useCase.execute(
        const ChangeLanguage(Optional.of('es')),
      );

      // Assert
      expect(errorOf(result), storageDown);
    });

    test('should_fail_when_settings_cannot_be_read', () async {
      // Arrange
      settings.loadFailure = storageDown;
      final useCase = ChangeLanguageUseCase(settings);

      // Act
      final result = await useCase.execute(
        const ChangeLanguage(Optional.of('es')),
      );

      // Assert
      expect(errorOf(result), storageDown);
    });
  });

  group('GetUserSettingsUseCase', () {
    test('should_answer_defaults_when_nothing_is_saved', () async {
      // Arrange
      final useCase = GetUserSettingsUseCase(settings);

      // Act
      final result = await useCase.execute(const GetUserSettings());

      // Assert
      expect(valueOf(result), const UserSettings.defaults());
    });

    test('should_answer_saved_settings_when_player_changed_them', () async {
      // Arrange
      settings.settings = const UserSettings(
        language: Optional.of('es'),
        soundMuted: true,
        musicMuted: false,
      );
      final useCase = GetUserSettingsUseCase(settings);

      // Act
      final result = await useCase.execute(const GetUserSettings());

      // Assert
      expect(valueOf(result).language, const Optional.of('es'));
      expect(valueOf(result).soundMuted, isTrue);
    });

    test('should_fail_when_settings_cannot_be_read', () async {
      // Arrange
      settings.loadFailure = storageDown;
      final useCase = GetUserSettingsUseCase(settings);

      // Act
      final result = await useCase.execute(const GetUserSettings());

      // Assert
      expect(errorOf(result), storageDown);
    });
  });
}
