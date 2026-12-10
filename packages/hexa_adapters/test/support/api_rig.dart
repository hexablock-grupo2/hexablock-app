import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'expect_unreadable.dart';
import 'fake_jwt.dart';
import 'in_memory_key_value_store.dart';

/// A JSON answer, as the API sends it.
http.Response jsonResponse(
  int status,
  Object body, {
  Map<String, String>? headers,
}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json', ...?headers},
);

/// An answer with no body, such as a 201, a 204 or a 304.
http.Response emptyResponse(int status, {Map<String, String>? headers}) =>
    http.Response('', status, headers: headers ?? const {});

/// The API's error answer.
http.Response errorResponse(int status, String code) => jsonResponse(status, {
  'error': {'code': code, 'message': 'Message of $code', 'details': <Object>[]},
});

/// The JSON that [request] carries.
Object? bodyOf(http.Request request) => jsonDecode(request.body);

/// A [HexaApiClient] over a [MockClient]: no network and no waiting. Every
/// request that reaches the "server" is kept in [sent].
final class ApiRig {
  ApiRig(
    Future<http.Response> Function(http.Request request) respond, {
    Duration timeout = HexaApiClient.defaultTimeout,
  }) {
    api = HexaApiClient(
      client: MockClient((request) {
        sent.add(request);
        return respond(request);
      }),
      baseUrl: Uri.parse('https://api.example.test'),
      tokens: tokens,
      timeout: timeout,
    );
  }

  final List<http.Request> sent = [];
  final InMemorySecureKeyValueStore secrets = InMemorySecureKeyValueStore();
  late final SecureAuthTokenRepository tokens = SecureAuthTokenRepository(
    secrets,
  );
  late final HexaApiClient api;

  /// The account that [logIn] logs in, the first one on this device.
  static const ProgressOwner owner = ProgressOwner.account(
    'id-ana',
    isFirst: true,
  );

  /// The access token that [logIn] saves.
  static final String accessToken = fakeJwt({'userId': owner.id});

  /// Saves a pair of tokens, as a logged-in player has.
  Future<void> logIn() => mustSucceed(
    tokens.store(
      AuthTokens(accessToken: accessToken, refreshToken: 'refresh-1'),
    ),
  );
}
