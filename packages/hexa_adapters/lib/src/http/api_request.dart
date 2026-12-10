import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// A request to the API, described without the HTTP library.
///
/// [toString] leaves out the body and the headers on purpose: they may carry
/// a password or a token.
@immutable
final class ApiRequest {
  const ApiRequest({
    required this.method,
    required this.segments,
    this.query = const {},
    this.body = const Optional.empty(),
    this.authenticated = false,
    this.account = const Optional.empty(),
    this.headers = const {},
  });

  /// The HTTP method, such as `GET` or `POST`.
  final String method;

  /// The parts of the route, without encoding: `['games', gameId, 'levels']`.
  /// The client encodes each one, so an id with a `/`, a space or an accent
  /// stays one segment. `.`, `..` and an empty part cannot be sent, because
  /// a URL resolves them: the client answers `invalid-request`.
  final List<String> segments;

  /// The query parameters, without encoding.
  final Map<String, String> query;

  /// The JSON value to send as the body, if any.
  final Optional<Object> body;

  /// Whether the route needs the account: the client then sends the access
  /// token and renews it when it has expired.
  final bool authenticated;

  /// The id of the account whose data the request carries, if any. The
  /// client never sends the request with the tokens of another account.
  final Optional<String> account;

  /// Extra headers, such as `If-None-Match`. The client sets `Authorization`
  /// itself.
  final Map<String, String> headers;

  @override
  String toString() => 'ApiRequest($method /${segments.join('/')})';
}
