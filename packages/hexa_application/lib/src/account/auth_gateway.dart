import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/app_error.dart';
import 'auth_tokens.dart';

/// Output port to the accounts on the server (Gateway).
abstract interface class IAuthGateway {
  /// Logs in and returns the account's tokens. Wrong credentials are a
  /// [Failure].
  @useResult
  Future<Result<AuthTokens, AppError>> login(String email, String password);

  /// Creates an account. A taken email or username is a [Failure].
  @useResult
  Future<Result<void, AppError>> register(
    String email,
    String username,
    String password,
  );
}
