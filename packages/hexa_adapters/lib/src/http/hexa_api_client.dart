import 'dart:async';
import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:http/http.dart' as http;

import '../shared/adapter_errors.dart';
import '../shared/json_support.dart';
import 'account_id.dart';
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
/// - **No connection.** Any failure to get an answer (no connection, a TLS
///   error, a timeout) becomes [AdapterErrors.networkUnavailable]. A request
///   that timed out may still have reached the server and is not sent again.
///   For a refresh this means the server may have replaced the refresh token
///   without the app knowing: the next refresh is refused and the player has
///   to log in again.
/// - **Redirects.** They are not followed: the API never redirects, so a 3xx
///   is a failure (`http-<status>`).
/// - **Session.** A request that needs the account carries the access token.
///   When the server answers 401 the client asks for a new pair of tokens
///   once, saves it and sends the request once more. Requests that fail at
///   the same time share that single refresh. If the server refuses the
///   refresh token too, the tokens are deleted and the answer is
///   [AdapterErrors.unauthenticated]: the player has to log in again. If the
///   player logged out or in again while the refresh was running, the tokens
///   are left as they are and the answer is the same.
/// - **One account.** A request that names its account is never sent with the
///   tokens of another one, not even after a refresh: the answer is
///   [AdapterErrors.unauthenticated].
///
/// Tokens are never written to a log or to an error.
final class HexaApiClient {
  /// Throws [ArgumentError] when [baseUrl] is not an absolute `http` or
  /// `https` URL. Plain `http` is allowed for a server on the developer's
  /// machine.
  HexaApiClient({
    required this._client,
    required this._baseUrl,
    required this._tokens,
    this._timeout = defaultTimeout,
  }) {
    final isWebUrl = _baseUrl.scheme == 'http' || _baseUrl.scheme == 'https';
    if (!isWebUrl || _baseUrl.host.isEmpty) {
      throw ArgumentError.value(
        _baseUrl,
        'baseUrl',
        'must be an absolute http or https URL',
      );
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
    if (request.segments.any(_cannotBeSent)) {
      return const Failure(AdapterErrors.invalidRequest);
    }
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
    if (!_belongs(request, tokens)) {
      return const Failure(AdapterErrors.unauthenticated);
    }
    final first = await _exchange(request, accessToken: tokens.accessToken);
    if (first case Success(value: _Reply(status: 401))) {
      return switch (await _renewed(tokens.accessToken)) {
        Failure(:final error) => Failure(error),
        Success(:final value) when !_belongs(request, value) => const Failure(
          AdapterErrors.unauthenticated,
        ),
        Success(:final value) => _answerOf(
          await _exchange(request, accessToken: value.accessToken),
        ),
      };
    }
    return _answerOf(first);
  }

  /// A URL resolves `.` and `..` and drops empty parts, so they cannot be
  /// sent as one segment.
  static bool _cannotBeSent(String segment) =>
      segment.isEmpty || segment == '.' || segment == '..';

  /// Whether [tokens] are of the account that [request] names, if any.
  static bool _belongs(ApiRequest request, AuthTokens tokens) =>
      switch (request.account) {
        Empty() => true,
        Present(value: final id) =>
          accountIdOf(tokens.accessToken) == Optional.of(id),
      };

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
        segments: const ['auth', 'refresh'],
        body: Optional.of({'refreshToken': current.refreshToken}),
      ),
    );
    switch (reply) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: _Reply(status: 401)):
        if (await _sameSession(current) case Failure(:final error)) {
          return Failure(error);
        }
        // If clearing fails, the next request refreshes again and ends here.
        final _ = await _tokens.clear();
        return const Failure(AdapterErrors.unauthenticated);
      case Success():
        return _saveRenewed(current, _answerOf(reply));
    }
  }

  Future<Result<AuthTokens, AppError>> _saveRenewed(
    AuthTokens used,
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
    if (await _sameSession(used) case Failure(:final error)) {
      return Failure(error);
    }
    return switch (await _tokens.store(renewed)) {
      Failure(:final error) => Failure(error),
      Success() => Success(renewed),
    };
  }

  /// Succeeds when the saved tokens are still the ones [used] for the refresh.
  /// Otherwise the player logged out or in again meanwhile, and the answer of
  /// the server belongs to a session that no longer exists: it must not
  /// replace or delete the current one.
  Future<Result<void, AppError>> _sameSession(AuthTokens used) async {
    switch (await _tokens.current()) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: Present(:final value))
          when value.refreshToken == used.refreshToken:
        return const Success(null);
      case Success():
        return const Failure(AdapterErrors.unauthenticated);
    }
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
          bytes: response.bodyBytes,
        ),
      );
    } on Exception {
      // A timeout, a dropped connection and a TLS failure all mean the same
      // to the caller: there is no answer. Only the type matters, never the
      // message, which may carry the URL.
      return const Failure(AdapterErrors.networkUnavailable);
    }
  }

  Future<http.Response> _fetch(http.Request outgoing) async =>
      http.Response.fromStream(await _client.send(outgoing));

  http.Request _outgoing(ApiRequest request, String? accessToken) {
    final outgoing = http.Request(request.method.toUpperCase(), _urlOf(request))
      ..followRedirects = false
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

  /// The base URL followed by the encoded segments and the query. A base URL
  /// that has a path of its own (an API behind `/api`) keeps it. Anything
  /// else in the base URL (user info, query, fragment) is dropped.
  Uri _urlOf(ApiRequest request) => Uri(
    scheme: _baseUrl.scheme,
    host: _baseUrl.host,
    port: _baseUrl.hasPort ? _baseUrl.port : null,
    pathSegments: [
      ..._baseUrl.pathSegments.where((segment) => segment.isNotEmpty),
      ...request.segments,
    ],
    queryParameters: request.query.isEmpty ? null : request.query,
  );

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
    if (reply.status == 204 || reply.status == 304 || reply.bytes.isEmpty) {
      return Success(ApiResponse(status: reply.status, headers: reply.headers));
    }
    final String text;
    switch (reply.text) {
      case Present(:final value):
        text = value;
      case Empty():
        return const Failure(AdapterErrors.invalidResponse);
    }
    if (text.trim().isEmpty) {
      return Success(ApiResponse(status: reply.status, headers: reply.headers));
    }
    try {
      final json = jsonDecode(text);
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
    if (reply.text case Present(:final value)) {
      if (readJsonObject(value) case Present(value: {'error': final error})) {
        if (error is Map<String, dynamic>) {
          final code = error['code'];
          final message = error['message'];
          if (code is String && code.isNotEmpty) {
            return AppError(
              code,
              message is String ? message : fallbackMessage,
            );
          }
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
    required this.bytes,
  });

  final int status;
  final Map<String, String> headers;
  final List<int> bytes;

  /// The body as UTF-8 text, or empty when the bytes are not valid UTF-8.
  Optional<String> get text {
    try {
      return Optional.of(utf8.decode(bytes));
    } on FormatException {
      return const Optional<String>.empty();
    }
  }
}
