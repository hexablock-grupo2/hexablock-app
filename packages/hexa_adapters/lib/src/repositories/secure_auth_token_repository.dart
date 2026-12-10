import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../http/auth_token_source.dart';
import '../storage/json_reading.dart';
import '../storage/secure_key_value_store.dart';

/// Keeps the tokens of the logged-in account encrypted on the device
/// (Repository).
///
/// Both tokens are saved as one value, so one is never saved without the
/// other.
final class SecureAuthTokenRepository
    implements IAuthTokenRepository, IAuthTokenSource {
  SecureAuthTokenRepository(this._store);

  static const String _key = 'auth-tokens';

  final ISecureKeyValueStore _store;

  /// Tokens that cannot be read are no use: the player has to log in again.
  @override
  Future<bool> isAuthenticated() async => switch (await current()) {
    Success(value: Present()) => true,
    _ => false,
  };

  /// Empty when nothing is saved, and also when what is saved cannot be read
  /// (see [isAuthenticated]): either way the player has to log in. It never
  /// fails.
  @override
  Future<Result<Optional<AuthTokens>, AppError>> current() async =>
      switch (await readSavedJson(_store, _key)) {
        Success(
          value: Present(
            value: {
              'accessToken': final String access,
              'refreshToken': final String refresh,
            },
          ),
        ) =>
          Success(
            Optional.of(AuthTokens(accessToken: access, refreshToken: refresh)),
          ),
        _ => const Success(Optional.empty()),
      };

  @override
  @useResult
  Future<Result<void, AppError>> store(AuthTokens tokens) => _store.write(
    _key,
    jsonEncode({
      'accessToken': tokens.accessToken,
      'refreshToken': tokens.refreshToken,
    }),
  );

  @override
  @useResult
  Future<Result<void, AppError>> clear() => _store.delete(_key);
}
