import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'auth_gateway.dart';
import 'auth_token_repository.dart';
import 'login.dart';

/// Logs in to the player's account and keeps its tokens on this device.
final class LoginUseCase implements ICommandService<Login, void> {
  LoginUseCase(this._auth, this._tokens);

  final IAuthGateway _auth;
  final IAuthTokenRepository _tokens;

  /// Wrong credentials, no network or a failure to save the tokens come
  /// back as a [Failure]; nothing is saved unless the login succeeded.
  @override
  Future<Result<void, AppError>> execute(Login command) async =>
      switch (await _auth.login(command.email, command.password)) {
        Failure(:final error) => Failure(error),
        Success(value: final tokens) => await _tokens.store(tokens),
      };
}
