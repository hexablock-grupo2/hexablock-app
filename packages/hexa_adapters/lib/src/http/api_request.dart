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
    required this.path,
    this.query = const {},
    this.body = const Optional.empty(),
    this.authenticated = false,
    this.headers = const {},
  });

  /// The HTTP method, such as `GET` or `POST`.
  final String method;

  /// The route, such as `/progress`. It is added to the base URL of the
  /// client.
  final String path;

  /// The query parameters, without encoding.
  final Map<String, String> query;

  /// The JSON value to send as the body, if any.
  final Optional<Object> body;

  /// Whether the route needs the account: the client then sends the access
  /// token and renews it when it has expired.
  final bool authenticated;

  /// Extra headers, such as `If-None-Match`. The client sets `Authorization`
  /// itself.
  final Map<String, String> headers;

  @override
  String toString() => 'ApiRequest($method $path)';
}
