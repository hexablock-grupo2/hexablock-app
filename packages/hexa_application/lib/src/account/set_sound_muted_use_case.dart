import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'audio_control.dart';
import 'set_sound_muted.dart';
import 'settings_repository.dart';

/// Mutes or unmutes the sound effects: saves the setting, then applies it.
///
/// When saving fails, the sound is left as it was, so what the player
/// hears always matches what is saved.
final class SetSoundMutedUseCase
    implements ICommandService<SetSoundMuted, void> {
  SetSoundMutedUseCase(this._settings, this._audio);

  final ISettingsRepository _settings;
  final IAudioControl _audio;

  @override
  Future<Result<void, AppError>> execute(SetSoundMuted command) async {
    switch (await _settings.load()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final settings):
        final saved = await _settings.save(
          settings.withSoundMuted(command.muted),
        );
        if (saved case Failure(:final error)) {
          return Failure(error);
        }
        await _audio.setSoundMuted(command.muted);
        return const Success(null);
    }
  }
}
