import 'package:hexa_common/hexa_common.dart';

/// Settings fixed when the app is built, read once at startup.
final class AppConfig {
  const AppConfig({this.apiBaseUrl = const Optional.empty()});

  /// Reads `--dart-define=API_BASE_URL=<url>`. Without it the app is offline.
  factory AppConfig.fromEnvironment() =>
      AppConfig.fromApiBaseUrl(const String.fromEnvironment('API_BASE_URL'));

  /// Builds the settings from the text given for the API base URL.
  ///
  /// Text that is empty, or is not an absolute `http` or `https` URL, means
  /// no server: the app starts offline instead of stopping.
  factory AppConfig.fromApiBaseUrl(String text) {
    final url = Uri.tryParse(text.trim());
    final isWebUrl =
        url != null &&
        (url.scheme == 'http' || url.scheme == 'https') &&
        url.host.isNotEmpty;
    return AppConfig(
      apiBaseUrl: isWebUrl ? Optional.of(url) : const Optional.empty(),
    );
  }

  /// The address of the API, or empty when there is no server.
  final Optional<Uri> apiBaseUrl;

  /// Whether the app runs without a server.
  bool get isOffline => !apiBaseUrl.isPresent;
}
