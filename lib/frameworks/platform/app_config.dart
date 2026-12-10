import 'package:flutter/foundation.dart';
import 'package:hexa_common/hexa_common.dart';

/// Settings fixed when the app is built, read once at startup.
final class AppConfig {
  const AppConfig({
    this.apiBaseUrl = const Optional.empty(),
    this.hasInvalidUrl = false,
  });

  /// Reads `--dart-define=API_BASE_URL=<url>`. Without it the app is offline.
  factory AppConfig.fromEnvironment() =>
      AppConfig.fromApiBaseUrl(const String.fromEnvironment('API_BASE_URL'));

  /// Builds the settings from the text given for the API base URL.
  ///
  /// Only an absolute `https` URL is accepted. Plain `http` is accepted too
  /// when [allowHttp] is true, which it is in debug builds only (on Android it
  /// also needs cleartext traffic to be allowed, which this app does not do).
  ///
  /// Blank text means no server. Text that is not accepted also means no
  /// server, so the app starts offline instead of stopping, and
  /// [hasInvalidUrl] tells the composition root to log why.
  factory AppConfig.fromApiBaseUrl(String text, {bool allowHttp = kDebugMode}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const AppConfig();
    }
    final url = Uri.tryParse(trimmed);
    final accepted =
        url != null &&
        url.host.isNotEmpty &&
        (url.scheme == 'https' || (allowHttp && url.scheme == 'http'));
    return accepted
        ? AppConfig(apiBaseUrl: Optional.of(url))
        : const AppConfig(hasInvalidUrl: true);
  }

  /// The address of the API, or empty when there is no server.
  final Optional<Uri> apiBaseUrl;

  /// Whether a URL was given but could not be used, so the app is offline
  /// by mistake and not by choice.
  final bool hasInvalidUrl;

  /// Whether the app runs without a server.
  bool get isOffline => !apiBaseUrl.isPresent;
}
