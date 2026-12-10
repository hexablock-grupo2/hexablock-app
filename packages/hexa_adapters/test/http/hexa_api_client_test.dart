import 'dart:async';
import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/fake_jwt.dart';
import '../support/in_memory_key_value_store.dart';

http.Response _json(int status, Object body, {Map<String, String>? headers}) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json', ...?headers},
    );

http.Response _error(int status, String code) => _json(status, {
  'error': {'code': code, 'message': 'Message of $code', 'details': <Object>[]},
});

http.Response _tokenPair(int number) => _json(200, {
  'accessToken': 'access-$number',
  'refreshToken': 'refresh-$number',
});

AuthTokens _tokens(int number) =>
    AuthTokens(accessToken: 'access-$number', refreshToken: 'refresh-$number');

/// The JSON of [response]. Fails the test when it has none.
Object _jsonOf(ApiResponse response) => switch (response.json) {
  Present(:final value) => value,
  Empty() => throw StateError('The response has no JSON'),
};

/// A token source that answers [reads] in order, one per `current()` call,
/// and [replaced] to every `replaceIf`.
final class _ScriptedTokenSource implements IAuthTokenSource {
  _ScriptedTokenSource(this.reads, {this.replaced = const Success(true)});

  final List<Result<Optional<AuthTokens>, AppError>> reads;
  final Result<bool, AppError> replaced;

  @override
  Future<Result<bool, AppError>> replaceIf(
    AuthTokens used,
    AuthTokens renewed,
  ) async => replaced;

  @override
  Future<Result<void, AppError>> clearIf(AuthTokens used) async =>
      const Success(null);

  @override
  Future<Result<Optional<AuthTokens>, AppError>> current() async =>
      reads.removeAt(0);

  @override
  Future<Result<void, AppError>> store(AuthTokens tokens) async =>
      const Success(null);

  @override
  Future<Result<void, AppError>> clear() async => const Success(null);
}

/// Lets every pending event of the test run, without waiting for real time.
Future<void> _settle() async {
  for (var turn = 0; turn < 20; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  final base = Uri.parse('https://api.example.test');
  const authenticatedGet = ApiRequest(
    method: 'GET',
    segments: ['progress'],
    authenticated: true,
  );

  late InMemorySecureKeyValueStore store;
  late SecureAuthTokenRepository tokens;
  late List<http.Request> sent;

  setUp(() {
    store = InMemorySecureKeyValueStore();
    tokens = SecureAuthTokenRepository(store);
    sent = [];
  });

  HexaApiClient clientFor(
    Future<http.Response> Function(http.Request request) handler, {
    Uri? baseUrl,
    Duration timeout = HexaApiClient.defaultTimeout,
  }) => HexaApiClient(
    client: MockClient((request) {
      sent.add(request);
      return handler(request);
    }),
    baseUrl: baseUrl ?? base,
    tokens: tokens,
    timeout: timeout,
  );

  Future<void> logIn(int number) => mustSucceed(tokens.store(_tokens(number)));

  List<http.Request> sentTo(String path) =>
      sent.where((request) => request.url.path == path).toList();

  group('HexaApiClient request building', () {
    test(
      'should_send_to_base_url_path_and_query_when_request_has_them',
      () async {
        // Arrange
        final client = clientFor((_) async => _json(200, <Object>[]));

        // Act
        final result = await client.send(
          const ApiRequest(
            method: 'GET',
            segments: ['leaderboards', 'hexa-fit'],
            query: {'levelId': 'hexa-fit-01', 'limit': '5'},
          ),
        );

        // Assert
        expect(result.isSuccess, isTrue);
        expect(sent.single.method, 'GET');
        expect(
          sent.single.url.toString(),
          'https://api.example.test/leaderboards/hexa-fit'
          '?levelId=hexa-fit-01&limit=5',
        );
      },
    );

    test('should_keep_the_base_path_when_base_url_has_one', () async {
      // Arrange
      final client = clientFor(
        (_) async => _json(200, <Object>[]),
        baseUrl: Uri.parse('https://example.test/api/'),
      );

      // Act
      final result = await client.send(
        const ApiRequest(method: 'GET', segments: ['progress']),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(sent.single.url.toString(), 'https://example.test/api/progress');
    });

    test('should_add_no_query_mark_when_request_has_no_query', () async {
      // Arrange
      final client = clientFor((_) async => _json(200, <Object>[]));

      // Act
      final result = await client.send(
        const ApiRequest(method: 'GET', segments: ['progress']),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(sent.single.url.hasQuery, isFalse);
    });

    test('should_send_json_body_when_request_has_a_body', () async {
      // Arrange
      final client = clientFor((_) async => http.Response('', 201));

      // Act
      final result = await client.send(
        const ApiRequest(
          method: 'post',
          segments: ['auth', 'login'],
          body: Optional.of({'email': 'ana@example.com', 'password': 'pw'}),
        ),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(sent.single.method, 'POST');
      expect(
        sent.single.headers['content-type'],
        startsWith('application/json'),
      );
      expect(jsonDecode(sent.single.body), {
        'email': 'ana@example.com',
        'password': 'pw',
      });
    });

    test('should_send_extra_headers_when_request_has_them', () async {
      // Arrange
      final client = clientFor((_) async => http.Response('', 304));

      // Act
      await client.send(
        const ApiRequest(
          method: 'GET',
          segments: ['games', 'hexa-fit', 'levels'],
          headers: {'If-None-Match': '"etag-1"'},
        ),
      );

      // Assert
      expect(sent.single.headers['if-none-match'], '"etag-1"');
    });

    test(
      'should_not_send_authorization_when_request_is_not_authenticated',
      () async {
        // Arrange
        await logIn(1);
        final client = clientFor((_) async => _json(200, <Object>[]));

        // Act
        await client.send(
          const ApiRequest(method: 'GET', segments: ['leaderboards', 'x']),
        );

        // Assert
        expect(sent.single.headers.containsKey('authorization'), isFalse);
      },
    );

    test(
      'should_send_bearer_access_token_when_request_is_authenticated',
      () async {
        // Arrange
        await logIn(1);
        final client = clientFor((_) async => _json(200, <Object>[]));

        // Act
        final result = await client.send(authenticatedGet);

        // Assert
        expect(result.isSuccess, isTrue);
        expect(sent.single.headers['authorization'], 'Bearer access-1');
      },
    );

    test('should_ignore_authorization_header_when_caller_sets_one', () async {
      // Arrange
      await logIn(1);
      final client = clientFor((_) async => _json(200, <Object>[]));

      // Act
      await client.send(
        const ApiRequest(
          method: 'GET',
          segments: ['progress'],
          authenticated: true,
          headers: {'Authorization': 'Bearer forged'},
        ),
      );

      // Assert
      expect(sent.single.headers['authorization'], 'Bearer access-1');
    });

    test('should_not_follow_redirects_when_sending', () async {
      // Arrange
      final client = clientFor((_) async => http.Response('', 204));

      // Act
      await client.send(const ApiRequest(method: 'GET', segments: ['x']));

      // Assert
      expect(sent.single.followRedirects, isFalse);
    });

    test(
      'should_keep_each_segment_whole_when_ids_have_special_characters',
      () async {
        // Arrange
        final client = clientFor((_) async => _json(200, <Object>[]));
        const id = 'a b/c?d#e%f+g&h=i é';

        // Act
        final result = await client.send(
          const ApiRequest(method: 'GET', segments: ['games', id, 'levels']),
        );

        // Assert
        expect(result.isSuccess, isTrue);
        expect(sent.single.url.pathSegments, ['games', id, 'levels']);
        expect(sent.single.url.hasQuery, isFalse);
        expect(sent.single.url.hasFragment, isFalse);
      },
    );

    test(
      'should_round_trip_query_values_when_they_have_special_characters',
      () async {
        // Arrange
        final client = clientFor((_) async => _json(200, <Object>[]));
        const query = {
          'space key': 'a b',
          'amp': 'x&y',
          'eq': 'x=y',
          'hash': 'x#y',
          'plus': 'x+y',
          'accent': 'é ñ',
          'slash': 'x/y',
        };

        // Act
        final result = await client.send(
          const ApiRequest(method: 'GET', segments: ['x'], query: query),
        );

        // Assert
        expect(result.isSuccess, isTrue);
        expect(sent.single.url.queryParameters, query);
        expect(sent.single.url.hasFragment, isFalse);
      },
    );

    test('should_not_send_when_a_segment_is_a_dot_segment_or_empty', () async {
      // Arrange
      final client = clientFor((_) async => _json(200, <Object>[]));

      // Act
      final results = [
        for (final bad in ['..', '.', ''])
          await client.send(
            ApiRequest(method: 'GET', segments: ['games', bad, 'levels']),
          ),
      ];

      // Assert
      expect(results.map(errorOf), everyElement(AdapterErrors.invalidRequest));
      expect(sent, isEmpty);
    });

    test('should_ignore_the_query_and_fragment_of_the_base_url', () async {
      // Arrange
      final client = clientFor(
        (_) async => _json(200, <Object>[]),
        baseUrl: Uri.parse('https://example.test/api?x=1#top'),
      );

      // Act
      await client.send(const ApiRequest(method: 'GET', segments: ['x']));

      // Assert
      expect(sent.single.url.toString(), 'https://example.test/api/x');
    });

    test('should_keep_the_port_when_base_url_has_one', () async {
      // Arrange
      final client = clientFor(
        (_) async => _json(200, <Object>[]),
        baseUrl: Uri.parse('http://localhost:3000'),
      );

      // Act
      await client.send(const ApiRequest(method: 'GET', segments: ['x']));

      // Assert
      expect(sent.single.url.toString(), 'http://localhost:3000/x');
    });

    test('should_throw_when_base_url_is_not_http_or_https', () {
      // Arrange
      final ftp = Uri.parse('ftp://example.test');

      // Act
      HexaApiClient build() => HexaApiClient(
        client: MockClient((_) async => http.Response('', 200)),
        baseUrl: ftp,
        tokens: tokens,
      );

      // Assert
      expect(build, throwsArgumentError);
    });

    test('should_throw_when_base_url_is_not_absolute', () {
      // Arrange
      final relative = Uri.parse('/api');

      // Act
      HexaApiClient build() => HexaApiClient(
        client: MockClient((_) async => http.Response('', 200)),
        baseUrl: relative,
        tokens: tokens,
      );

      // Assert
      expect(build, throwsArgumentError);
    });
  });

  group('HexaApiClient answers', () {
    test('should_answer_status_json_and_headers_when_status_is_200', () async {
      // Arrange
      final client = clientFor(
        (_) async => _json(
          200,
          [
            {'rank': 1},
          ],
          headers: {'ETag': '"abc"'},
        ),
      );

      // Act
      final response = valueOf(
        await client.send(const ApiRequest(method: 'GET', segments: ['x'])),
      );

      // Assert
      expect(response.status, 200);
      expect(_jsonOf(response), [
        {'rank': 1},
      ]);
      expect(response.headers['etag'], '"abc"');
    });

    test('should_answer_empty_json_when_status_is_204', () async {
      // Arrange
      final client = clientFor((_) async => http.Response('', 204));

      // Act
      final response = valueOf(
        await client.send(
          const ApiRequest(method: 'PUT', segments: ['progress']),
        ),
      );

      // Assert
      expect(response.status, 204);
      expect(response.json, const Optional<Object>.empty());
    });

    test(
      'should_answer_empty_json_when_status_is_201_with_empty_body',
      () async {
        // Arrange
        final client = clientFor((_) async => http.Response('', 201));

        // Act
        final response = valueOf(
          await client.send(
            const ApiRequest(method: 'POST', segments: ['auth', 'register']),
          ),
        );

        // Assert
        expect(response.status, 201);
        expect(response.json.isPresent, isFalse);
      },
    );

    test('should_not_decode_body_when_status_is_204_or_304', () async {
      // Arrange
      final client = clientFor(
        (request) async =>
            http.Response('not json', request.method == 'PUT' ? 204 : 304),
      );

      // Act
      final put = valueOf(
        await client.send(
          const ApiRequest(method: 'PUT', segments: ['progress']),
        ),
      );
      final get = valueOf(
        await client.send(const ApiRequest(method: 'GET', segments: ['x'])),
      );

      // Assert
      expect(put.status, 204);
      expect(put.json.isPresent, isFalse);
      expect(get.status, 304);
      expect(get.json.isPresent, isFalse);
    });

    test('should_answer_success_without_json_when_status_is_304', () async {
      // Arrange
      final client = clientFor((_) async => http.Response('', 304));

      // Act
      final response = valueOf(
        await client.send(const ApiRequest(method: 'GET', segments: ['x'])),
      );

      // Assert
      expect(response.status, 304);
      expect(response.json.isPresent, isFalse);
    });

    test('should_answer_empty_json_when_success_body_is_blank', () async {
      // Arrange
      final client = clientFor((_) async => http.Response('  \n', 200));

      // Act
      final response = valueOf(
        await client.send(const ApiRequest(method: 'GET', segments: ['x'])),
      );

      // Assert
      expect(response.json.isPresent, isFalse);
    });

    test('should_answer_empty_json_when_success_body_is_json_null', () async {
      // Arrange
      final client = clientFor((_) async => http.Response('null', 200));

      // Act
      final response = valueOf(
        await client.send(const ApiRequest(method: 'GET', segments: ['x'])),
      );

      // Assert
      expect(response.json.isPresent, isFalse);
    });

    test('should_read_accents_when_body_is_utf8', () async {
      // Arrange
      final client = clientFor(
        (_) async =>
            http.Response.bytes(utf8.encode('{"player":"Ñandú"}'), 200),
      );

      // Act
      final response = valueOf(
        await client.send(const ApiRequest(method: 'GET', segments: ['x'])),
      );

      // Assert
      expect(_jsonOf(response), {'player': 'Ñandú'});
    });

    test(
      'should_fail_with_invalid_response_when_success_body_is_not_json',
      () async {
        // Arrange
        final client = clientFor(
          (_) async => http.Response('<html>hi</html>', 200),
        );

        // Act
        final result = await client.send(
          const ApiRequest(method: 'GET', segments: ['x']),
        );

        // Assert
        expect(errorOf(result), AdapterErrors.invalidResponse);
      },
    );
  });

  group('HexaApiClient errors', () {
    test('should_map_error_body_code_when_status_409', () async {
      // Arrange
      final client = clientFor((_) async => _error(409, 'email-taken'));

      // Act
      final result = await client.send(
        const ApiRequest(method: 'POST', segments: ['auth', 'register']),
      );

      // Assert
      expect(
        errorOf(result),
        const AppError('email-taken', 'Message of email-taken'),
      );
    });

    test('should_map_status_code_when_error_body_is_missing', () async {
      // Arrange
      final client = clientFor((_) async => http.Response('', 503));

      // Act
      final result = await client.send(
        const ApiRequest(method: 'GET', segments: ['x']),
      );

      // Assert
      expect(errorOf(result).code, 'http-503');
    });

    test('should_map_status_code_when_error_body_is_not_json', () async {
      // Arrange
      final client = clientFor(
        (_) async => http.Response('<html>bad gateway</html>', 502),
      );

      // Act
      final result = await client.send(
        const ApiRequest(method: 'GET', segments: ['x']),
      );

      // Assert
      expect(errorOf(result).code, 'http-502');
    });

    test('should_map_status_code_when_error_body_has_no_code', () async {
      // Arrange
      final client = clientFor(
        (_) async => _json(500, {
          'error': {'message': 'boom'},
        }),
      );

      // Act
      final result = await client.send(
        const ApiRequest(method: 'GET', segments: ['x']),
      );

      // Assert
      expect(errorOf(result).code, 'http-500');
    });

    test('should_map_status_code_when_error_field_is_not_an_object', () async {
      // Arrange
      final client = clientFor((_) async => _json(400, {'error': 'bad'}));

      // Act
      final result = await client.send(
        const ApiRequest(method: 'GET', segments: ['x']),
      );

      // Assert
      expect(errorOf(result).code, 'http-400');
    });

    test('should_keep_server_code_when_error_message_is_missing', () async {
      // Arrange
      final client = clientFor(
        (_) async => _json(404, {
          'error': {'code': 'unknown-game'},
        }),
      );

      // Act
      final result = await client.send(
        const ApiRequest(method: 'GET', segments: ['x']),
      );

      // Assert
      expect(errorOf(result).code, 'unknown-game');
    });

    test(
      'should_map_status_code_when_status_is_an_unexpected_redirect',
      () async {
        // Arrange
        final client = clientFor((_) async => http.Response('', 301));

        // Act
        final result = await client.send(
          const ApiRequest(method: 'GET', segments: ['x']),
        );

        // Assert
        expect(errorOf(result).code, 'http-301');
      },
    );

    test(
      'should_answer_network_unavailable_when_client_throws_another_exception',
      () async {
        // Arrange
        final client = clientFor(
          (_) async => throw const FormatException('tls handshake failed'),
        );

        // Act
        final result = await client.send(
          const ApiRequest(method: 'GET', segments: ['x']),
        );

        // Assert
        expect(errorOf(result), AdapterErrors.networkUnavailable);
      },
    );

    test('should_answer_network_unavailable_when_client_exception', () async {
      // Arrange
      final client = clientFor(
        (_) async => throw http.ClientException('connection refused'),
      );

      // Act
      final result = await client.send(
        const ApiRequest(method: 'GET', segments: ['x']),
      );

      // Assert
      expect(errorOf(result), AdapterErrors.networkUnavailable);
    });

    test(
      'should_answer_network_unavailable_when_client_throws_timeout',
      () async {
        // Arrange
        final client = clientFor((_) async => throw TimeoutException('slow'));

        // Act
        final result = await client.send(
          const ApiRequest(method: 'GET', segments: ['x']),
        );

        // Assert
        expect(errorOf(result), AdapterErrors.networkUnavailable);
      },
    );

    test(
      'should_answer_network_unavailable_when_server_does_not_answer_in_time',
      () async {
        // Arrange
        final never = Completer<http.Response>();
        final client = clientFor((_) => never.future, timeout: Duration.zero);

        // Act
        final result = await client.send(
          const ApiRequest(method: 'GET', segments: ['x']),
        );

        // Assert
        expect(errorOf(result), AdapterErrors.networkUnavailable);
      },
    );

    test('should_send_a_post_once_when_it_times_out', () async {
      // Arrange
      final never = Completer<http.Response>();
      final client = clientFor((_) => never.future, timeout: Duration.zero);

      // Act
      final result = await client.send(
        const ApiRequest(
          method: 'POST',
          segments: ['leaderboards', 'hexa-lines', 'results'],
          body: Optional.of({'outcome': 'defeat', 'score': 10}),
        ),
      );
      await _settle();

      // Assert
      expect(errorOf(result), AdapterErrors.networkUnavailable);
      expect(sent, hasLength(1));
    });

    test('should_fail_with_invalid_response_when_body_is_not_utf8', () async {
      // Arrange
      final client = clientFor(
        (_) async => http.Response.bytes([0x7b, 0xff, 0xfe, 0x7d], 200),
      );

      // Act
      final result = await client.send(
        const ApiRequest(method: 'GET', segments: ['x']),
      );

      // Assert
      expect(errorOf(result), AdapterErrors.invalidResponse);
    });

    test('should_map_status_code_when_error_body_is_not_utf8', () async {
      // Arrange
      final client = clientFor(
        (_) async => http.Response.bytes([0xff, 0xfe], 500),
      );

      // Act
      final result = await client.send(
        const ApiRequest(method: 'GET', segments: ['x']),
      );

      // Assert
      expect(errorOf(result).code, 'http-500');
    });

    test('should_not_expose_the_body_or_tokens_when_printing_requests_and_responses', () async {
      // Arrange
      final client = clientFor((_) async => _tokenPair(1));
      const request = ApiRequest(
        method: 'POST',
        segments: ['auth', 'login'],
        body: Optional.of({'password': 'secret-password'}),
        headers: {'Authorization': 'Bearer secret-token'},
      );

      // Act
      final response = valueOf(await client.send(request));

      // Assert
      expect('$request', 'ApiRequest(POST /auth/login)');
      expect('$response', 'ApiResponse(200)');
    });
  });

  group('HexaApiClient token source failures', () {
    test(
      'should_fail_with_the_source_error_when_renewed_tokens_cannot_be_saved',
      () async {
        // Arrange
        final source = _ScriptedTokenSource([
          Success(Optional.of(_tokens(1))),
          Success(Optional.of(_tokens(1))),
        ], replaced: const Failure(AppError.storageUnavailable()));
        final client = HexaApiClient(
          client: MockClient((request) async {
            sent.add(request);
            return request.url.path == '/auth/refresh'
                ? _tokenPair(2)
                : _error(401, 'unauthenticated');
          }),
          baseUrl: base,
          tokens: source,
        );

        // Act
        final result = await client.send(authenticatedGet);

        // Assert
        expect(errorOf(result), const AppError.storageUnavailable());
        expect(sentTo('/progress'), hasLength(1));
      },
    );

    test('should_fail_unauthenticated_and_not_retry_when_the_session_changed_before_saving', () async {
      // Arrange
      final source = _ScriptedTokenSource([
        Success(Optional.of(_tokens(1))),
        Success(Optional.of(_tokens(1))),
      ], replaced: const Success(false));
      final client = HexaApiClient(
        client: MockClient((request) async {
          sent.add(request);
          return request.url.path == '/auth/refresh'
              ? _tokenPair(2)
              : _error(401, 'unauthenticated');
        }),
        baseUrl: base,
        tokens: source,
      );

      // Act
      final result = await client.send(authenticatedGet);

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(sentTo('/progress'), hasLength(1));
    });

    test(
      'should_fail_with_the_source_error_when_tokens_cannot_be_read',
      () async {
        // Arrange
        final source = _ScriptedTokenSource([
          const Failure(AppError.storageUnavailable()),
        ]);
        final client = HexaApiClient(
          client: MockClient((request) async {
            sent.add(request);
            return _json(200, <Object>[]);
          }),
          baseUrl: base,
          tokens: source,
        );

        // Act
        final result = await client.send(authenticatedGet);

        // Assert
        expect(errorOf(result), const AppError.storageUnavailable());
        expect(sent, isEmpty);
      },
    );

    test('should_fail_with_the_source_error_when_tokens_cannot_be_read_for_refresh', () async {
      // Arrange
      final source = _ScriptedTokenSource([
        Success(Optional.of(_tokens(1))),
        const Failure(AppError.storageUnavailable()),
      ]);
      final client = HexaApiClient(
        client: MockClient((request) async {
          sent.add(request);
          return _error(401, 'unauthenticated');
        }),
        baseUrl: base,
        tokens: source,
      );

      // Act
      final result = await client.send(authenticatedGet);

      // Assert
      expect(errorOf(result), const AppError.storageUnavailable());
      expect(sentTo('/auth/refresh'), isEmpty);
    });
  });

  group('HexaApiClient accounts', () {
    const anaRequest = ApiRequest(
      method: 'GET',
      segments: ['progress'],
      authenticated: true,
      account: Optional.of('id-ana'),
    );

    AuthTokens tokensOf(String account) => AuthTokens(
      accessToken: fakeJwt({'userId': account}),
      refreshToken: 'refresh-$account',
    );

    test('should_send_when_the_account_is_the_one_logged_in', () async {
      // Arrange
      await mustSucceed(tokens.store(tokensOf('id-ana')));
      final client = clientFor((_) async => _json(200, <Object>[]));

      // Act
      final result = await client.send(anaRequest);

      // Assert
      expect(result.isSuccess, isTrue);
    });

    test('should_not_send_when_another_account_is_logged_in', () async {
      // Arrange
      await mustSucceed(tokens.store(tokensOf('id-bob')));
      final client = clientFor((_) async => _json(200, <Object>[]));

      // Act
      final result = await client.send(anaRequest);

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(sent, isEmpty);
      expect(await tokens.isAuthenticated(), isTrue);
    });

    test(
      'should_not_repeat_with_other_tokens_when_the_account_changed',
      () async {
        // Arrange
        await mustSucceed(tokens.store(tokensOf('id-ana')));
        final gate = Completer<void>();
        final client = clientFor((_) async {
          await gate.future;
          return _error(401, 'unauthenticated');
        });
        final pending = client.send(anaRequest);
        await _settle();
        await mustSucceed(tokens.store(tokensOf('id-bob')));

        // Act
        gate.complete();
        final result = await pending;

        // Assert
        expect(errorOf(result), AdapterErrors.unauthenticated);
        expect(sent, hasLength(1));
      },
    );
  });

  group('HexaApiClient session', () {
    test('should_not_send_when_no_token_and_authenticated', () async {
      // Arrange
      final client = clientFor((_) async => _json(200, <Object>[]));

      // Act
      final result = await client.send(authenticatedGet);

      // Assert
      expect(errorOf(result).code, 'unauthenticated');
      expect(sent, isEmpty);
    });

    test(
      'should_not_send_when_saved_tokens_are_unreadable_and_authenticated',
      () async {
        // Arrange
        await logIn(1);
        store.corruptAll('{broken');
        final client = clientFor((_) async => _json(200, <Object>[]));

        // Act
        final result = await client.send(authenticatedGet);

        // Assert
        expect(errorOf(result), AdapterErrors.unauthenticated);
        expect(sent, isEmpty);
      },
    );

    test('should_refresh_once_and_retry_when_401', () async {
      // Arrange
      await logIn(1);
      final client = clientFor((request) async {
        if (request.url.path == '/auth/refresh') {
          return _tokenPair(2);
        }
        return request.headers['authorization'] == 'Bearer access-2'
            ? _json(200, <Object>[])
            : _error(401, 'unauthenticated');
      });

      // Act
      final result = await client.send(authenticatedGet);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(sent.map((request) => request.url.path), [
        '/progress',
        '/auth/refresh',
        '/progress',
      ]);
      expect(jsonDecode(sentTo('/auth/refresh').single.body), {
        'refreshToken': 'refresh-1',
      });
      expect(
        sentTo('/auth/refresh').single.headers.containsKey('authorization'),
        isFalse,
      );
      expect(valueOf(await tokens.current()), Optional.of(_tokens(2)));
    });

    test(
      'should_send_the_same_body_again_when_request_is_retried_after_refresh',
      () async {
        // Arrange
        await logIn(1);
        final client = clientFor((request) async {
          if (request.url.path == '/auth/refresh') {
            return _tokenPair(2);
          }
          return request.headers['authorization'] == 'Bearer access-2'
              ? http.Response('', 204)
              : _error(401, 'unauthenticated');
        });
        const put = ApiRequest(
          method: 'PUT',
          segments: ['progress'],
          authenticated: true,
          body: Optional.of([
            {'gameId': 'hexa-lines', 'bestScore': 120, 'levels': <Object>[]},
          ]),
        );

        // Act
        final result = await client.send(put);

        // Assert
        expect(result.isSuccess, isTrue);
        final puts = sentTo('/progress');
        expect(puts, hasLength(2));
        expect(puts.last.body, puts.first.body);
      },
    );

    test('should_share_one_refresh_when_concurrent_requests_get_401', () async {
      // Arrange
      await logIn(1);
      final refreshGate = Completer<void>();
      final client = clientFor((request) async {
        if (request.url.path == '/auth/refresh') {
          await refreshGate.future;
          return _tokenPair(2);
        }
        return request.headers['authorization'] == 'Bearer access-2'
            ? _json(200, <Object>[])
            : _error(401, 'unauthenticated');
      });
      final pending = [
        for (var i = 0; i < 3; i++) client.send(authenticatedGet),
      ];
      await _settle();

      // Act
      refreshGate.complete();
      final results = await Future.wait(pending);

      // Assert
      expect(results.every((result) => result.isSuccess), isTrue);
      expect(sentTo('/auth/refresh'), hasLength(1));
      expect(sentTo('/progress'), hasLength(6));
    });

    test('should_not_refresh_again_when_another_request_already_renewed_the_tokens', () async {
      // Arrange
      await logIn(1);
      final slowGate = Completer<void>();
      final client = clientFor((request) async {
        if (request.url.path == '/auth/refresh') {
          return _tokenPair(2);
        }
        if (request.headers['authorization'] == 'Bearer access-2') {
          return _json(200, <Object>[]);
        }
        if (request.headers['x-slow'] == '1') {
          await slowGate.future;
        }
        return _error(401, 'unauthenticated');
      });
      final slow = client.send(
        const ApiRequest(
          method: 'GET',
          segments: ['progress'],
          authenticated: true,
          headers: {'x-slow': '1'},
        ),
      );
      await _settle();
      await client.send(authenticatedGet);

      // Act
      slowGate.complete();
      final result = await slow;

      // Assert
      expect(result.isSuccess, isTrue);
      expect(sentTo('/auth/refresh'), hasLength(1));
    });

    test('should_refresh_again_when_a_later_request_gets_401', () async {
      // Arrange
      await logIn(1);
      var issued = 1;
      var accepted = 0;
      final client = clientFor((request) async {
        if (request.url.path == '/auth/refresh') {
          issued++;
          accepted = issued;
          return _tokenPair(issued);
        }
        return request.headers['authorization'] == 'Bearer access-$accepted'
            ? _json(200, <Object>[])
            : _error(401, 'unauthenticated');
      });
      await mustSucceed(client.send(authenticatedGet));
      accepted = 0;

      // Act
      final result = await client.send(authenticatedGet);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(sentTo('/auth/refresh'), hasLength(2));
      expect(valueOf(await tokens.current()), Optional.of(_tokens(3)));
    });

    test('should_clear_tokens_when_refresh_answers_401', () async {
      // Arrange
      await logIn(1);
      final client = clientFor(
        (request) async => _error(401, 'unauthenticated'),
      );

      // Act
      final result = await client.send(authenticatedGet);

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(valueOf(await tokens.current()).isPresent, isFalse);
      expect(await tokens.isAuthenticated(), isFalse);
      expect(sentTo('/progress'), hasLength(1));
    });

    test(
      'should_send_retried_request_at_most_once_when_retry_answers_401',
      () async {
        // Arrange
        await logIn(1);
        final client = clientFor((request) async {
          if (request.url.path == '/auth/refresh') {
            return _tokenPair(2);
          }
          return _error(401, 'unauthenticated');
        });

        // Act
        final result = await client.send(authenticatedGet);

        // Assert
        expect(errorOf(result).code, 'unauthenticated');
        expect(sentTo('/progress'), hasLength(2));
        expect(sentTo('/auth/refresh'), hasLength(1));
        expect(valueOf(await tokens.current()), Optional.of(_tokens(2)));
      },
    );

    test(
      'should_not_refresh_when_request_is_not_authenticated_and_gets_401',
      () async {
        // Arrange
        await logIn(1);
        final client = clientFor(
          (_) async => _error(401, 'invalid-credentials'),
        );

        // Act
        final result = await client.send(
          const ApiRequest(method: 'POST', segments: ['auth', 'login']),
        );

        // Assert
        expect(errorOf(result).code, 'invalid-credentials');
        expect(sent, hasLength(1));
        expect(valueOf(await tokens.current()), Optional.of(_tokens(1)));
      },
    );

    test('should_keep_tokens_when_refresh_cannot_reach_the_server', () async {
      // Arrange
      await logIn(1);
      final client = clientFor((request) async {
        if (request.url.path == '/auth/refresh') {
          throw http.ClientException('offline');
        }
        return _error(401, 'unauthenticated');
      });

      // Act
      final result = await client.send(authenticatedGet);

      // Assert
      expect(errorOf(result), AdapterErrors.networkUnavailable);
      expect(valueOf(await tokens.current()), Optional.of(_tokens(1)));
    });

    test('should_keep_tokens_when_refresh_answers_a_server_error', () async {
      // Arrange
      await logIn(1);
      final client = clientFor((request) async {
        if (request.url.path == '/auth/refresh') {
          return _error(500, 'internal');
        }
        return _error(401, 'unauthenticated');
      });

      // Act
      final result = await client.send(authenticatedGet);

      // Assert
      expect(errorOf(result).code, 'internal');
      expect(valueOf(await tokens.current()), Optional.of(_tokens(1)));
    });

    test(
      'should_fail_with_invalid_response_when_refresh_answer_has_no_tokens',
      () async {
        // Arrange
        await logIn(1);
        final client = clientFor((request) async {
          if (request.url.path == '/auth/refresh') {
            return _json(200, {'accessToken': 'only-access'});
          }
          return _error(401, 'unauthenticated');
        });

        // Act
        final result = await client.send(authenticatedGet);

        // Assert
        expect(errorOf(result), AdapterErrors.invalidResponse);
        expect(valueOf(await tokens.current()), Optional.of(_tokens(1)));
      },
    );

    test(
      'should_fail_with_invalid_response_when_refresh_answer_is_not_json',
      () async {
        // Arrange
        await logIn(1);
        final client = clientFor((request) async {
          if (request.url.path == '/auth/refresh') {
            return http.Response('not json', 200);
          }
          return _error(401, 'unauthenticated');
        });

        // Act
        final result = await client.send(authenticatedGet);

        // Assert
        expect(errorOf(result), AdapterErrors.invalidResponse);
      },
    );

    test(
      'should_fail_with_storage_unavailable_when_new_tokens_cannot_be_saved',
      () async {
        // Arrange
        await logIn(1);
        final client = clientFor((request) async {
          if (request.url.path == '/auth/refresh') {
            store.failWrites = true;
            return _tokenPair(2);
          }
          return _error(401, 'unauthenticated');
        });

        // Act
        final result = await client.send(authenticatedGet);

        // Assert
        expect(errorOf(result), const AppError.storageUnavailable());
        expect(sentTo('/progress'), hasLength(1));
      },
    );

    test(
      'should_not_save_tokens_when_player_logs_out_during_the_refresh',
      () async {
        // Arrange
        await logIn(1);
        final refreshGate = Completer<void>();
        final client = clientFor((request) async {
          if (request.url.path == '/auth/refresh') {
            await refreshGate.future;
            return _tokenPair(2);
          }
          return _error(401, 'unauthenticated');
        });
        final pending = client.send(authenticatedGet);
        await _settle();
        await mustSucceed(tokens.clear());

        // Act
        refreshGate.complete();
        final result = await pending;

        // Assert
        expect(errorOf(result), AdapterErrors.unauthenticated);
        expect(valueOf(await tokens.current()).isPresent, isFalse);
        expect(sentTo('/progress'), hasLength(1));
      },
    );

    test('should_keep_new_tokens_when_player_logs_in_during_a_refresh_that_succeeds', () async {
      // Arrange
      await logIn(1);
      final refreshGate = Completer<void>();
      final client = clientFor((request) async {
        if (request.url.path == '/auth/refresh') {
          await refreshGate.future;
          return _tokenPair(2);
        }
        return _error(401, 'unauthenticated');
      });
      final pending = client.send(authenticatedGet);
      await _settle();
      await logIn(5);

      // Act
      refreshGate.complete();
      final result = await pending;

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(valueOf(await tokens.current()), Optional.of(_tokens(5)));
      expect(sentTo('/progress'), hasLength(1));
    });

    test('should_keep_new_tokens_when_player_logs_in_during_a_refresh_answered_401', () async {
      // Arrange
      await logIn(1);
      final refreshGate = Completer<void>();
      final client = clientFor((request) async {
        if (request.url.path == '/auth/refresh') {
          await refreshGate.future;
        }
        return _error(401, 'unauthenticated');
      });
      final pending = client.send(authenticatedGet);
      await _settle();
      await logIn(5);

      // Act
      refreshGate.complete();
      final result = await pending;

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(valueOf(await tokens.current()), Optional.of(_tokens(5)));
    });

    test('should_fail_unauthenticated_when_player_logs_out_while_request_is_pending', () async {
      // Arrange
      await logIn(1);
      final gate = Completer<void>();
      final client = clientFor((request) async {
        await gate.future;
        return _error(401, 'unauthenticated');
      });
      final pending = client.send(authenticatedGet);
      await _settle();
      await mustSucceed(tokens.clear());

      // Act
      gate.complete();
      final result = await pending;

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(sentTo('/auth/refresh'), isEmpty);
    });
  });
}
