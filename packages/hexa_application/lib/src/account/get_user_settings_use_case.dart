import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/query_service.dart';
import 'get_user_settings.dart';
import 'settings_repository.dart';
import 'user_settings.dart';

/// The player's settings, for the settings screen and for applying them
/// when the app opens.
final class GetUserSettingsUseCase
    implements IQueryService<GetUserSettings, UserSettings> {
  GetUserSettingsUseCase(this._settings);

  final ISettingsRepository _settings;

  @override
  Future<Result<UserSettings, AppError>> execute(GetUserSettings query) =>
      _settings.load();
}
