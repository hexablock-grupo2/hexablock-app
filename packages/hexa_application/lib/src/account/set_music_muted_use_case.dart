import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'audio_control.dart';
import 'set_music_muted.dart';
import 'settings_repository.dart';

/// Mutes or unmutes the music: saves the setting, then applies it.
///
/// When saving fails, the music is left as it was, so what the player
/// hears always matches what is saved.
final class SetMusicMutedUseCase
    implements ICommandService<SetMusicMuted, void> {
  SetMusicMutedUseCase(this._settings, this._audio);

  final ISettingsRepository _settings;
  final IAudioControl _audio;

  @override
  Future<Result<void, AppError>> execute(SetMusicMuted command) async {
    switch (await _settings.load()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final settings):
        final saved = await _settings.save(
          settings.withMusicMuted(command.muted),
        );
        if (saved case Failure(:final error)) {
          return Failure(error);
        }
        await _audio.setMusicMuted(command.muted);
        return const Success(null);
    }
  }
}
