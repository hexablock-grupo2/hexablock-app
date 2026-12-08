import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'auth_gateway.dart';
import 'register_user.dart';

/// Creates an account on the server. Logging in is a separate step.
final class RegisterUserUseCase implements ICommandService<RegisterUser, void> {
  RegisterUserUseCase(this._auth);

  final IAuthGateway _auth;

  @override
  Future<Result<void, AppError>> execute(RegisterUser command) =>
      _auth.register(command.email, command.username, command.password);
}
