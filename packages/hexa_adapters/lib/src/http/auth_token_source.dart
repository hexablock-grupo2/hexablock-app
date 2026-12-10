import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// Where the API client reads and replaces the tokens of the account.
///
/// Layer 2's [IAuthTokenRepository] only says whether there are tokens; the
/// client also needs their value, to send them and to refresh them.
abstract interface class IAuthTokenSource {
  /// The saved tokens, or empty when nobody is logged in.
  Future<Result<Optional<AuthTokens>, AppError>> current();

  /// Saves [tokens] in place of the previous ones.
  @useResult
  Future<Result<void, AppError>> store(AuthTokens tokens);

  /// Deletes the saved tokens: the player has to log in again.
  @useResult
  Future<Result<void, AppError>> clear();
}
