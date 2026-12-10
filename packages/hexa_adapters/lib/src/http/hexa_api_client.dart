import 'dart:async';
import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:http/http.dart' as http;

import '../shared/adapter_errors.dart';
import '../shared/json_support.dart';
import 'api_request.dart';
import 'api_response.dart';
import 'auth_token_source.dart';

/// The one place that talks HTTP with the HexaBlock API: it builds the
/// request, sends it, and turns every outcome into a `Result`, so the
/// gateways never see a status code, an exception or a token.
///
/// - **Failed status.** The error body `{error: {code, message}}` becomes an
///   [AppError] with the server's code. Without that body the code is
///   `http-<status>`.
/// - **No connection.** A connection failure or a timeout becomes
///   [AdapterErrors.networkUnavailable].
/// - **Session.** A request that needs the account carries the access token.
///   When the server answers 401 the client asks for a new pair of tokens
///   once, saves it and sends the request once more. Requests that fail at
///   the same time share that single refresh. If the server refuses the
///   refresh token too, the tokens are deleted and the answer is
///   [AdapterErrors.unauthenticated]: the player has to log in again.
///
/// Tokens are never written to a log or to an error.
final class HexaApiClient {
  /// Throws [ArgumentError] when [baseUrl] is not an absolute URL.
  HexaApiClient({
    required this._client,
    required this._baseUrl,
    required this._tokens,
    this._timeout = defaultTimeout,
  }) {
    if (!_baseUrl.hasScheme || _baseUrl.host.isEmpty) {
      throw ArgumentError.value(_baseUrl, 'baseUrl', 'must be an absolute URL');
    }
  }

  /// How long a request may take before it counts as a lost connection.
  static const Duration defaultTimeout = Duration(seconds: 10);

  final http.Client _client;
  final Uri _baseUrl;
  final IAuthTokenSource _tokens;
  final Duration _timeout;

  /// The refresh in progress, shared by the requests that need it.
  Future<Result<AuthTokens, AppError>>? _renewing;

  /// Sends [request] and answers the server's reply, or why there is none.
  Future<Result<ApiResponse, AppError>> send(ApiRequest request) async {
    if (!request.authenticated) {
      return _answerOf(await _exchange(request));
    }
    final AuthTokens tokens;
    switch (await _tokens.current()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: Empty()):
        return const Failure(AdapterErrors.unauthenticated);
      case Success(value: Present(:final value)):
        tokens = value;
    }
    final first = await _exchange(request, accessToken: tokens.accessToken);
    if (first case Success(value: _Reply(status: 401))) {
      return switch (await _renewed(tokens.accessToken)) {
        Failure(:final error) => Failure(error),
        Success(:final value) => _answerOf(
          await _exchange(request, accessToken: value.accessToken),
        ),
      };
    }
    return _answerOf(first);
  }

  /// The new tokens, asked for once however many requests need them.
  Future<Result<AuthTokens, AppError>> _renewed(String usedAccessToken) =>
      _renewing ??= _renew(usedAccessToken)
          .whenComplete(() => _renewing = null);

  Future<Result<AuthTokens, AppError>> _renew(String usedAccessToken) async {
    final AuthTokens current;
    switch (await _tokens.current()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: Empty()):
        return const Failure(AdapterErrors.unauthenticated);
      case Success(value: Present(:final value)):
        current = value;
    }
    // Another request renewed them after this one was sent: do not use up the
    // new refresh token.
    if (current.accessToken != usedAccessToken) {
      return Success(current);
    }
    final reply = await _exchange(
      ApiRequest(
        method: 'POST',
        path: '/auth/refresh',
        body: Optional.of({'refreshToken': current.refreshToken}),
      ),
    );
    switch (reply) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: _Reply(status: 401)):
        // If clearing fails, the next request refreshes again and ends here.
        final _ = await _tokens.clear();
        return const Failure(AdapterErrors.unauthenticated);
      case Success():
        return _saveRenewed(_answerOf(reply));
    }
  }

  Future<Result<AuthTokens, AppError>> _saveRenewed(
    Result<ApiResponse, AppError> answer,
  ) async {
    final ApiResponse response;
    switch (answer) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        response = value;
    }
    final AuthTokens renewed;
    switch (response.json) {
      case Present(
        value: {
          'accessToken': final String access,
          'refreshToken': final String refresh,
        },
      ):
        renewed = AuthTokens(accessToken: access, refreshToken: refresh);
      case _:
        return const Failure(AdapterErrors.invalidResponse);
    }
    return switch (await _tokens.store(renewed)) {
      Failure(:final error) => Failure(error),
      Success() => Success(renewed),
    };
  }

  Future<Result<_Reply, AppError>> _exchange(
    ApiRequest request, {
    String? accessToken,
  }) async {
    final outgoing = _outgoing(request, accessToken);
    try {
      final response = await _fetch(outgoing).timeout(_timeout);
      return Success(
        _Reply(
          status: response.statusCode,
          headers: {
            for (final header in response.headers.entries)
              header.key.toLowerCase(): header.value,
          },
          body: utf8.decode(response.bodyBytes, allowMalformed: true),
        ),
      );
    } on TimeoutException {
      return const Failure(AdapterErrors.networkUnavailable);
    } on http.ClientException {
      return const Failure(AdapterErrors.networkUnavailable);
    }
  }

  Future<http.Response> _fetch(http.Request outgoing) async =>
      http.Response.fromStream(await _client.send(outgoing));

  http.Request _outgoing(ApiRequest request, String? accessToken) {
    final outgoing = http.Request(request.method.toUpperCase(), _urlOf(request))
      ..headers['accept'] = 'application/json';
    if (request.body case Present(:final value)) {
      outgoing
        ..headers['content-type'] = 'application/json'
        ..body = jsonEncode(value);
    }
    outgoing.headers.addAll(request.headers);
    if (accessToken != null) {
      outgoing.headers['authorization'] = 'Bearer $accessToken';
    }
    return outgoing;
  }

  /// The base URL with the route and the query added. A base URL that has a
  /// path of its own (an API behind `/api`) keeps it.
  Uri _urlOf(ApiRequest request) {
    final query = {..._baseUrl.queryParameters, ...request.query};
    return _baseUrl.replace(
      pathSegments: [
        ..._baseUrl.pathSegments.where((segment) => segment.isNotEmpty),
        ...request.path.split('/').where((segment) => segment.isNotEmpty),
      ],
      queryParameters: query.isEmpty ? null : query,
    );
  }

  Result<ApiResponse, AppError> _answerOf(Result<_Reply, AppError> exchange) {
    final _Reply reply;
    switch (exchange) {
      case Failure(:final error):
        return Failure(error);
      case Success(:final value):
        reply = value;
    }
    final succeeded =
        (reply.status >= 200 && reply.status < 300) || reply.status == 304;
    if (!succeeded) {
      return Failure(_errorOf(reply));
    }
    // A 204 and a 304 have no body by definition, and the API sends none on
    // a 201 either: there is nothing to decode.
    if (reply.status == 204 ||
        reply.status == 304 ||
        reply.body.trim().isEmpty) {
      return Success(ApiResponse(status: reply.status, headers: reply.headers));
    }
    try {
      final json = jsonDecode(reply.body);
      return Success(
        ApiResponse(
          status: reply.status,
          json: json == null
              ? const Optional.empty()
              : Optional.of(json as Object),
          headers: reply.headers,
        ),
      );
    } on FormatException {
      return const Failure(AdapterErrors.invalidResponse);
    }
  }

  AppError _errorOf(_Reply reply) {
    final fallbackMessage = 'The server answered with status ${reply.status}.';
    if (readJsonObject(reply.body) case Present(
      value: {'error': final error},
    )) {
      if (error is Map<String, dynamic>) {
        final code = error['code'];
        final message = error['message'];
        if (code is String && code.isNotEmpty) {
          return AppError(code, message is String ? message : fallbackMessage);
        }
      }
    }
    return AppError('http-${reply.status}', fallbackMessage);
  }
}

/// What the server answered, before the status is judged.
final class _Reply {
  const _Reply({
    required this.status,
    required this.headers,
    required this.body,
  });

  final int status;
  final Map<String, String> headers;
  final String body;
}
