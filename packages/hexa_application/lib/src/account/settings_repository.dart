import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/app_error.dart';
import 'user_settings.dart';

/// Output port that keeps the player's settings on this device
/// (Repository).
abstract interface class ISettingsRepository {
  /// The saved settings, or [UserSettings.defaults] when nothing is saved.
  @useResult
  Future<Result<UserSettings, AppError>> load();

  /// Saves [settings] in place of the previous ones. It fails with
  /// [AppError.storageUnavailable] when the device cannot write.
  @useResult
  Future<Result<void, AppError>> save(UserSettings settings);
}
