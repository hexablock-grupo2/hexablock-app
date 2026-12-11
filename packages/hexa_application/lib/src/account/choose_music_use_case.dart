import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'audio_control.dart';
import 'choose_music.dart';
import 'settings_repository.dart';

/// Chooses the music track: saves the setting, then applies it.
///
/// When saving fails, the music is left as it was, so what the player
/// hears always matches what is saved.
final class ChooseMusicUseCase implements ICommandService<ChooseMusic, void> {
  ChooseMusicUseCase(this._settings, this._audio);

  final ISettingsRepository _settings;
  final IAudioControl _audio;

  @override
  Future<Result<void, AppError>> execute(ChooseMusic command) async {
    switch (await _settings.load()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final settings):
        final saved = await _settings.save(
          settings.withMusicTrack(command.track),
        );
        if (saved case Failure(:final error)) {
          return Failure(error);
        }
        await _audio.chooseMusic(command.track);
        return const Success(null);
    }
  }
}
