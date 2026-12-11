import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'audio_control.dart';
import 'set_music_volume.dart';
import 'settings_repository.dart';

/// Sets the volume of the music: saves the setting, then applies it.
///
/// When saving fails, the volume is left as it was, so what the player
/// hears always matches what is saved.
final class SetMusicVolumeUseCase
    implements ICommandService<SetMusicVolume, void> {
  SetMusicVolumeUseCase(this._settings, this._audio);

  final ISettingsRepository _settings;
  final IAudioControl _audio;

  @override
  Future<Result<void, AppError>> execute(SetMusicVolume command) async {
    switch (await _settings.load()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final settings):
        final changed = settings.withMusicVolume(command.volume);
        final saved = await _settings.save(changed);
        if (saved case Failure(:final error)) {
          return Failure(error);
        }
        await _audio.setMusicVolume(changed.musicVolume);
        return const Success(null);
    }
  }
}
