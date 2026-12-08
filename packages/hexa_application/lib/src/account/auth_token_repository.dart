import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/app_error.dart';
import 'auth_tokens.dart';

/// Output port that keeps the tokens of the logged-in account on this
/// device (Repository).
abstract interface class IAuthTokenRepository {
  /// Whether there are tokens saved. Not being logged in is not an error.
  Future<bool> isAuthenticated();

  /// Saves [tokens] in place of the previous ones. It fails with
  /// [AppError.storageUnavailable] when the device cannot write.
  @useResult
  Future<Result<void, AppError>> store(AuthTokens tokens);

  /// Deletes the saved tokens: logs out.
  @useResult
  Future<Result<void, AppError>> clear();
}
