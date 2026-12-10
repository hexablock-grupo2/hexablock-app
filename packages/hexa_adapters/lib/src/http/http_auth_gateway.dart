import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';
import 'api_request.dart';
import 'hexa_api_client.dart';

/// Layer 2's [IAuthGateway] over the HexaBlock API (Gateway).
///
/// It sends the credentials and nothing else: the tokens are kept by the use
/// case that logs in, and the passwords never leave this class in an error.
final class HttpAuthGateway implements IAuthGateway {
  HttpAuthGateway(this._api);

  final HexaApiClient _api;

  /// `POST /auth/login`. It fails with the server's code, such as
  /// `invalid-credentials`, and with [AdapterErrors.invalidResponse] when the
  /// answer has no pair of tokens.
  @override
  @useResult
  Future<Result<AuthTokens, AppError>> login(
    String email,
    String password,
  ) async {
    final result = await _api.send(
      ApiRequest(
        method: 'POST',
        segments: const ['auth', 'login'],
        body: Optional.of({'email': email, 'password': password}),
      ),
    );
    switch (result) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        return switch (value.json) {
          Present(
            value: {
              'accessToken': final String access,
              'refreshToken': final String refresh,
            },
          ) =>
            Success(AuthTokens(accessToken: access, refreshToken: refresh)),
          _ => const Failure(AdapterErrors.invalidResponse),
        };
    }
  }

  /// `POST /auth/register`. The server answers 201 with no body.
  @override
  @useResult
  Future<Result<void, AppError>> register(
    String email,
    String username,
    String password,
  ) async {
    final result = await _api.send(
      ApiRequest(
        method: 'POST',
        segments: const ['auth', 'register'],
        body: Optional.of({
          'email': email,
          'username': username,
          'password': password,
        }),
      ),
    );
    return switch (result) {
      Failure(:final error) => Failure(error),
      Success() => const Success(null),
    };
  }
}
