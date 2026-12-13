import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/app_error.dart';

/// Output port that keeps the ids of themes the player has unlocked
/// (Repository).
abstract interface class IThemeUnlockRepository {
  /// The theme ids that were unlocked and persisted so far.
  @useResult
  Future<Result<Set<String>, AppError>> loadUnlocked();

  /// Persists the unlocked [themeIds]. Fails with
  /// [AppError.storageUnavailable] when the device cannot write.
  @useResult
  Future<Result<void, AppError>> saveUnlocked(Set<String> themeIds);
}
