import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/fakes/in_memory_settings_store.dart';
import 'package:hexablock_app/adapters/presentation/fakes/silent_audio_control.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_view.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_view_model.dart';

void main() {
  test('should_follow_device_language_when_nothing_was_saved', () async {
    // Arrange
    final viewModel = SettingsViewModel(
      store: InMemorySettingsStore(),
      audio: SilentAudioControl(),
    );

    // Act
    await viewModel.load();

    // Assert
    expect(viewModel.settings.languageCode, isNull);
    expect(viewModel.isLoaded, isTrue);
  });

  test('should_save_language_when_user_picks_english', () async {
    // Arrange
    final store = InMemorySettingsStore();
    final viewModel = SettingsViewModel(
      store: store,
      audio: SilentAudioControl(),
    );
    await viewModel.load();

    // Act
    await viewModel.setLanguage('en');

    // Assert
    expect(viewModel.settings.languageCode, 'en');
    expect((await store.load()).languageCode, 'en');
  });

  test('should_reject_language_when_code_is_not_supported', () async {
    // Arrange
    final viewModel = SettingsViewModel(
      store: InMemorySettingsStore(),
      audio: SilentAudioControl(),
    );

    // Act
    Future<void> act() => viewModel.setLanguage('fr');

    // Assert
    await expectLater(act, throwsArgumentError);
    expect(viewModel.settings.languageCode, isNull);
  });

  test('should_mute_audio_and_save_when_sound_is_muted', () async {
    // Arrange
    final store = InMemorySettingsStore();
    final audio = SilentAudioControl();
    final viewModel = SettingsViewModel(store: store, audio: audio);

    // Act
    await viewModel.setSoundMuted(true);

    // Assert
    expect(audio.soundMuted, isTrue);
    expect(audio.musicMuted, isFalse);
    expect((await store.load()).soundMuted, isTrue);
  });

  test('should_apply_saved_mute_to_audio_when_settings_load', () async {
    // Arrange
    final audio = SilentAudioControl();
    final viewModel = SettingsViewModel(
      store: InMemorySettingsStore(const SettingsView(musicMuted: true)),
      audio: audio,
    );

    // Act
    await viewModel.load();

    // Assert
    expect(audio.musicMuted, isTrue);
  });

  test('should_notify_listeners_when_a_setting_changes', () async {
    // Arrange
    final viewModel = SettingsViewModel(
      store: InMemorySettingsStore(),
      audio: SilentAudioControl(),
    );
    var notified = 0;
    viewModel.addListener(() => notified++);

    // Act
    await viewModel.setMusicMuted(true);

    // Assert
    expect(notified, 1);
  });
}
