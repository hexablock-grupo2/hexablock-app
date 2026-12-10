import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'auth_token_repository.dart';
import 'logout.dart';

/// Logs out by deleting the tokens on this device. The server is not asked, so
/// it works without a network.
final class LogoutUseCase implements ICommandService<Logout, void> {
  LogoutUseCase(this._tokens);

  final IAuthTokenRepository _tokens;

  /// Fails with [AppError.storageUnavailable] when the device cannot delete
  /// the tokens.
  @override
  Future<Result<void, AppError>> execute(Logout command) => _tokens.clear();
}
