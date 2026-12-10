import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The HexaBlock API with its accounts, in memory. Anyone can log in, and the
/// account of `ana@example.com` is `ana`.
class FakeServer {
  /// Where the app believes the server is.
  static const String url = 'https://api.example.test';

  /// The progress of each account, by game.
  final Map<String, Map<String, Object?>> progress = {};

  /// The results each account sent, in order.
  final List<({String account, Map<String, Object?> result})> results = [];

  /// The levels of each game, as the API writes them.
  final Map<String, List<Object?>> levels = {};

  /// The requests received, as `METHOD /path`.
  final List<String> requests = [];

  /// The requests that carried a token, as `METHOD /path`.
  final List<String> authorized = [];

  /// Every token given to a player.
  final List<String> tokens = [];

  /// While it is true, nothing reaches the server.
  bool unreachable = false;

  /// While it is true, the server takes the requests and never answers.
  bool silent = false;

  /// Whether the app closed its connection.
  bool closed = false;

  http.Client connect() => _Connection(this);

  Future<http.Response> _respond(http.Request request) async {
    requests.add('${request.method} ${request.url.path}');
    if (request.headers.containsKey('authorization')) {
      authorized.add('${request.method} ${request.url.path}');
    }
    if (unreachable) {
      throw http.ClientException('no network', request.url);
    }
    if (silent) {
      return Completer<http.Response>().future;
    }
    return switch ((request.method, request.url.pathSegments)) {
      ('POST', ['auth', 'login']) => _logIn(request),
      ('POST', ['auth', 'register']) => _json(201, null),
      ('GET', ['games', final game, 'levels']) => _json(
        200,
        levels[game] ?? const <Object>[],
      ),
      ('GET', ['progress']) => _json(200, [
        ...?progress[_accountOf(request)]?.values,
      ]),
      ('PUT', ['progress']) => _saveProgress(request),
      ('POST', ['leaderboards', _, 'results']) => _saveResult(request),
      ('GET', ['leaderboards', final game]) => _leaderboard(
        game,
        request.url.queryParameters['levelId'],
      ),
      _ => _json(404, null),
    };
  }

  http.Response _logIn(http.Request request) {
    final body = jsonDecode(request.body) as Map<String, Object?>;
    final account = (body['email']! as String).split('@').first;
    String token(String type) => [
      _base64({'alg': 'HS256'}),
      _base64({'userId': account, 'type': type, 'number': tokens.length}),
      'signature',
    ].join('.');
    final access = token('access');
    final refresh = token('refresh');
    tokens.addAll([access, refresh]);
    return _json(200, {'accessToken': access, 'refreshToken': refresh});
  }

  http.Response _saveProgress(http.Request request) {
    final mine = progress.putIfAbsent(_accountOf(request), () => {});
    for (final entry in jsonDecode(request.body) as List<Object?>) {
      final game = entry! as Map<String, Object?>;
      mine[game['gameId']! as String] = game;
    }
    return _json(204, null);
  }

  http.Response _saveResult(http.Request request) {
    results.add((
      account: _accountOf(request),
      result: jsonDecode(request.body) as Map<String, Object?>,
    ));
    return _json(201, null);
  }

  http.Response _leaderboard(String game, String? level) => _json(200, [
    for (final (index, (:account, :result))
        in results
            .where(
              (sent) =>
                  sent.result['gameId'] == game &&
                  sent.result['levelId'] == level,
            )
            .indexed)
      {
        'rank': index + 1,
        'player': account,
        'score': result['score'],
        'stars': result['stars'],
      },
  ]);

  static String _accountOf(http.Request request) {
    final payload = request.headers['authorization']!.split('.')[1];
    final claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(payload))),
    );
    return (claims as Map<String, Object?>)['userId']! as String;
  }

  static String _base64(Map<String, Object?> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

  static http.Response _json(int status, Object? body) => http.Response(
    body == null ? '' : jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

class _Connection extends http.BaseClient {
  _Connection(this._server) : _client = MockClient(_server._respond);

  final FakeServer _server;
  final MockClient _client;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _client.send(request);

  @override
  void close() => _server.closed = true;
}
