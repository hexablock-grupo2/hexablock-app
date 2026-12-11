import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/common/app_error.dart';
import 'package:hexablock_app/adapters/presentation/common/result.dart';
import 'package:hexablock_app/adapters/presentation/fakes/in_memory_settings_store.dart';
import 'package:hexablock_app/adapters/presentation/fakes/silent_audio_control.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_view.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_view_model.dart';

SettingsView _value(Result<SettingsView, AppError> result) =>
    (result as Success<SettingsView, AppError>).value;

void main() {
  test('should_follow_device_language_when_nothing_was_saved', () async {
    // Arrange
    final viewModel = SettingsViewModel(
      store: InMemorySettingsStore(),
      audio: SilentAudioControl(),
    );

    // Act
    final result = await viewModel.settings();

    // Assert
    expect(_value(result).languageCode, isNull);
  });

  test('should_save_language_when_user_picks_english', () async {
    // Arrange
    final store = InMemorySettingsStore();
    final viewModel = SettingsViewModel(
      store: store,
      audio: SilentAudioControl(),
    );

    // Act
    final result = await viewModel.changeLanguage('en');

    // Assert
    expect(result.isSuccess(), isTrue);
    expect((await store.load()).languageCode, 'en');
  });

  test('should_fail_when_language_is_not_supported', () async {
    // Arrange
    final store = InMemorySettingsStore();
    final viewModel = SettingsViewModel(
      store: store,
      audio: SilentAudioControl(),
    );

    // Act
    final result = await viewModel.changeLanguage('fr');

    // Assert
    expect(
      (result as Failure<void, AppError>).error.code,
      SettingsErrorCodes.unsupportedLanguage,
    );
    expect((await store.load()).languageCode, isNull);
  });

  test('should_mute_sound_and_save_when_sound_is_muted', () async {
    // Arrange
    final store = InMemorySettingsStore();
    final audio = SilentAudioControl();
    final viewModel = SettingsViewModel(store: store, audio: audio);

    // Act
    final result = await viewModel.setMuted(true);

    // Assert
    expect(result.isSuccess(), isTrue);
    expect(audio.soundMuted, isTrue);
    expect(audio.musicMuted, isFalse);
    expect((await store.load()).soundMuted, isTrue);
  });

  test('should_mute_music_and_keep_language_when_music_is_muted', () async {
    // Arrange
    final store = InMemorySettingsStore(const SettingsView(languageCode: 'es'));
    final audio = SilentAudioControl();
    final viewModel = SettingsViewModel(store: store, audio: audio);

    // Act
    await viewModel.setMusicMuted(true);

    // Assert
    final saved = await store.load();
    expect(audio.musicMuted, isTrue);
    expect(saved.musicMuted, isTrue);
    expect(saved.languageCode, 'es');
  });

  test('should_save_light_theme_and_keep_other_settings_when_set_dark_mode_false', () async {
    // Arrange
    final store = InMemorySettingsStore(
      const SettingsView(languageCode: 'es', soundMuted: true, isDark: true),
    );
    final viewModel = SettingsViewModel(
      store: store,
      audio: SilentAudioControl(),
    );

    // Act
    final result = await viewModel.setDarkMode(false);

    // Assert
    final saved = await store.load();
    expect(result.isSuccess(), isTrue);
    expect(saved.isDark, isFalse);
    expect(saved.languageCode, 'es');
    expect(saved.soundMuted, isTrue);
  });
}
