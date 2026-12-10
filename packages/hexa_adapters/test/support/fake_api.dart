import 'dart:async';
import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:http/http.dart' as http;

import 'api_rig.dart';
import 'fake_jwt.dart';

/// A request that reached the server, with the account of its token.
typedef ApiCall = ({String account, String method, String body});

/// The API with its accounts, kept in memory. Anyone can log in: the account
/// of `ana@example.com` has the id `id-ana`.
final class FakeApi {
  /// The best score of each account in each game.
  final Map<String, Map<String, int>> progress = {};

  /// The authenticated requests, in order.
  final List<ApiCall> calls = [];

  final Set<String> _validTokens = {};
  int _issued = 0;
  String _heldMethod = '';
  Completer<void> _gate = Completer();

  static String idOf(String player) => 'id-$player';

  /// The bodies that [player] sent with [method].
  List<Object?> sentBy(String player, String method) => [
    for (final call in calls)
      if (call.account == idOf(player) && call.method == method)
        jsonDecode(call.body),
  ];

  /// The next request with [method] gets no answer until [release].
  void hold(String method) {
    _heldMethod = method;
    _gate = Completer();
  }

  void release() => _gate.complete();

  /// Every token stops working, the ones for refreshing too.
  void expireSessions() => _validTokens.clear();

  Future<http.Response> respond(http.Request request) async {
    switch (request.url.path) {
      case '/auth/login':
        final email = _json(request)['email']! as String;
        return _newSession(idOf(email.split('@').first));
      case '/auth/refresh':
        final token = _json(request)['refreshToken']! as String;
        return _validTokens.contains(token)
            ? _newSession(_accountOf(token))
            : errorResponse(401, 'unauthenticated');
    }
    final token = request.headers['authorization']!.split(' ').last;
    final account = _accountOf(token);
    calls.add((account: account, method: request.method, body: request.body));
    if (request.method == _heldMethod) {
      _heldMethod = '';
      await _gate.future;
    }
    if (!_validTokens.contains(token)) {
      return errorResponse(401, 'unauthenticated');
    }
    return switch (request.method) {
      'GET' => jsonResponse(200, [
        for (final MapEntry(key: game, value: best)
            in (progress[account] ?? const <String, int>{}).entries)
          {'gameId': game, 'bestScore': best, 'levels': <Object>[]},
      ]),
      'PUT' => _merge(account, request),
      _ => emptyResponse(201),
    };
  }

  http.Response _merge(String account, http.Request request) {
    final saved = progress.putIfAbsent(account, () => {});
    for (final entry in jsonDecode(request.body) as List<dynamic>) {
      final JsonMap game = entry as JsonMap;
      final best = game['bestScore'] as int;
      final id = game['gameId'] as String;
      final before = saved[id] ?? 0;
      saved[id] = best > before ? best : before;
    }
    return emptyResponse(204);
  }

  http.Response _newSession(String account) {
    final tokens = [
      for (final type in ['access', 'refresh'])
        fakeJwt({'userId': account, 'type': type, 'number': _issued++}),
    ];
    _validTokens.addAll(tokens);
    return jsonResponse(200, {
      'accessToken': tokens.first,
      'refreshToken': tokens.last,
    });
  }

  static JsonMap _json(http.Request request) =>
      jsonDecode(request.body) as JsonMap;

  static String _accountOf(String token) => switch (accountIdOf(token)) {
    Present(:final value) => value,
    Empty() => throw StateError('Not a token of this server: $token'),
  };
}

/// The game of the tests: endless, so its progress is one score.
const GameId linesGame = GameId('hexa-lines');

/// Another one.
const GameId mergeGame = GameId('hexa-merge');
