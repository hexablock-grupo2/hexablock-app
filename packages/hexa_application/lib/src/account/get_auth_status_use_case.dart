import 'package:hexa_common/hexa_common.dart';

import '../shared/app_error.dart';
import '../shared/query_service.dart';
import 'auth_token_repository.dart';
import 'get_auth_status.dart';

/// Whether an account is logged in, for the account screen. It reads only the
/// device, so it works without a network.
final class GetAuthStatusUseCase implements IQueryService<GetAuthStatus, bool> {
  GetAuthStatusUseCase(this._tokens);

  final IAuthTokenRepository _tokens;

  @override
  Future<Result<bool, AppError>> execute(GetAuthStatus query) async =>
      Success(await _tokens.isAuthenticated());
}
