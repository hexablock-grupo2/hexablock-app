import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// A successful answer of the API: a 2xx status, or 304 when the copy the
/// caller has is current.
///
/// A failed status never becomes an [ApiResponse]: the client answers an
/// `AppError` instead. [toString] leaves out the body, which may carry tokens.
@immutable
final class ApiResponse {
  const ApiResponse({
    required this.status,
    this.json = const Optional.empty(),
    this.headers = const {},
  });

  final int status;

  /// The JSON body. Empty when the answer has none, such as a 204 or a 304.
  final Optional<Object> json;

  /// The headers, with lower case names.
  final Map<String, String> headers;

  @override
  String toString() => 'ApiResponse($status)';
}
