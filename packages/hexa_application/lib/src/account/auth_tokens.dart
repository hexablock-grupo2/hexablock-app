import 'package:meta/meta.dart';

/// The tokens the server gives after logging in.
///
/// [toString] is not overridden on purpose, so a token never ends up in a
/// log.
@immutable
final class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  /// Sent with every request that needs the player's account.
  final String accessToken;

  /// Used to get a new [accessToken] when it expires.
  final String refreshToken;

  @override
  bool operator ==(Object other) =>
      other is AuthTokens &&
      other.accessToken == accessToken &&
      other.refreshToken == refreshToken;

  @override
  int get hashCode => Object.hash(accessToken, refreshToken);
}
