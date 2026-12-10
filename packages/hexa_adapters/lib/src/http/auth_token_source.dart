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

  /// Saves [renewed] only if the saved tokens are still [used], and answers
  /// whether it did. Not saving means the player logged out or in again while
  /// the renewal was on its way, and that session must not be replaced.
  ///
  /// The check and the save cannot be split by [store], [clear] or another
  /// call of this.
  @useResult
  Future<Result<bool, AppError>> replaceIf(AuthTokens used, AuthTokens renewed);

  /// Deletes the saved tokens: the player has to log in again.
  @useResult
  Future<Result<void, AppError>> clear();

  /// Deletes the saved tokens only if they are still [used], with the same
  /// guarantee as [replaceIf].
  @useResult
  Future<Result<void, AppError>> clearIf(AuthTokens used);
}
