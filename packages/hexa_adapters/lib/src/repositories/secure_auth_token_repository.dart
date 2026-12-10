import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../http/auth_token_source.dart';
import '../shared/serial_queue.dart';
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

  /// Every change goes through this queue, so one never starts in the middle
  /// of another: a check of [replaceIf] or [clearIf] and its write are not
  /// split by a logout or a login.
  final SerialQueue _changes = SerialQueue();

  @override
  @useResult
  Future<Result<void, AppError>> store(AuthTokens tokens) =>
      _changes.add(() => _save(tokens));

  @override
  @useResult
  Future<Result<void, AppError>> clear() =>
      _changes.add(() => _store.delete(_key));

  @override
  @useResult
  Future<Result<bool, AppError>> replaceIf(
    AuthTokens used,
    AuthTokens renewed,
  ) => _changes.add<Result<bool, AppError>>(() async {
    if (!await _isSaved(used)) {
      return const Success(false);
    }
    return switch (await _save(renewed)) {
      Failure(:final error) => Failure(error),
      Success() => const Success(true),
    };
  });

  @override
  @useResult
  Future<Result<void, AppError>> clearIf(AuthTokens used) =>
      _changes.add<Result<void, AppError>>(() async {
        if (!await _isSaved(used)) {
          return const Success(null);
        }
        return _store.delete(_key);
      });

  Future<Result<void, AppError>> _save(AuthTokens tokens) => _store.write(
    _key,
    jsonEncode({
      'accessToken': tokens.accessToken,
      'refreshToken': tokens.refreshToken,
    }),
  );

  /// Whether the saved tokens are [used]: the same session, by its refresh
  /// token.
  Future<bool> _isSaved(AuthTokens used) async => switch (await current()) {
    Success(value: Present(:final value)) =>
      value.refreshToken == used.refreshToken,
    _ => false,
  };
}
