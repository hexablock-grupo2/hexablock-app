import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../http/account_id.dart';
import '../http/auth_token_source.dart';
import '../shared/adapter_errors.dart';
import '../storage/progress_owner.dart';

/// The tokens as the login sees them (Decorator): saving the tokens of an
/// account also makes it the owner of the progress on the device.
///
/// Only the login uses it. `HexaApiClient` keeps the plain repository,
/// because renewing the tokens of a session never changes the owner.
final class OwnerAuthTokenRepository implements IAuthTokenRepository {
  OwnerAuthTokenRepository(this._tokens, this._owners);

  final IAuthTokenSource _tokens;
  final ProgressOwners _owners;

  /// Whether there are tokens and they belong to the owner. They do not when
  /// a login was interrupted between its two writes: the player has to log
  /// in again.
  @override
  Future<bool> isAuthenticated() async =>
      switch ((await _tokens.current(), await _owners.current())) {
        (
          Success(value: Present(value: final tokens)),
          Success(value: final owner),
        ) =>
          accountIdOf(tokens.accessToken) == Optional.of(owner.id),
        _ => false,
      };

  /// Saves the tokens first and the owner after them. Between the two writes
  /// they disagree, and `HexaApiClient` sends nothing while they do.
  ///
  /// It fails with [AdapterErrors.invalidResponse], without saving anything,
  /// when the tokens do not say which account they belong to.
  @override
  @useResult
  Future<Result<void, AppError>> store(AuthTokens tokens) async {
    switch (accountIdOf(tokens.accessToken)) {
      case Empty():
        return const Failure(AdapterErrors.invalidResponse);
      case Present(value: final id):
        if (await _tokens.store(tokens) case Failure(:final error)) {
          return Failure(error);
        }
        return _owners.changeTo(id);
    }
  }

  /// Logs out. The owner does not change.
  @override
  @useResult
  Future<Result<void, AppError>> clear() => _tokens.clear();
}
