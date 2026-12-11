import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'choose_theme.dart';
import 'settings_repository.dart';

/// Chooses the theme and saves it. The screens read it from the settings;
/// nothing else has to be told.
final class ChooseThemeUseCase implements ICommandService<ChooseTheme, void> {
  ChooseThemeUseCase(this._settings);

  final ISettingsRepository _settings;

  @override
  Future<Result<void, AppError>> execute(ChooseTheme command) async =>
      switch (await _settings.load()) {
        Failure(:final error) => Failure(error),
        Success(value: final settings) => await _settings.save(
          settings.withTheme(command.theme),
        ),
      };
}
