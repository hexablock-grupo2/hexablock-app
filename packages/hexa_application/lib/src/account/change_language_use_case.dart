import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'change_language.dart';
import 'settings_repository.dart';

/// Changes the game's language and saves it. The screens read it from the
/// settings; nothing else has to be told.
final class ChangeLanguageUseCase
    implements ICommandService<ChangeLanguage, void> {
  ChangeLanguageUseCase(this._settings);

  final ISettingsRepository _settings;

  @override
  Future<Result<void, AppError>> execute(ChangeLanguage command) async =>
      switch (await _settings.load()) {
        Failure(:final error) => Failure(error),
        Success(value: final settings) => await _settings.save(
          settings.withLanguage(command.language),
        ),
      };
}
