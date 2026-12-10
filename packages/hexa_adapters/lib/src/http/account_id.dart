import 'dart:convert';

import 'package:hexa_common/hexa_common.dart';

import '../shared/json_support.dart';

// Letters, digits, `-` and `_` only: the id becomes part of a storage key.
final RegExp _validId = RegExp(r'^[A-Za-z0-9_-]+$');

/// The id of the account that [accessToken] belongs to, or empty when the
/// token does not say.
///
/// The token is a JWT: three Base64 parts with dots in between, and the
/// second one is a JSON object with the `userId` of the API (`sub` is the
/// standard name). The signature is not checked: that is the server's job,
/// and here the id only chooses where to save.
Optional<String> accountIdOf(String accessToken) {
  final parts = accessToken.split('.');
  if (parts.length != 3) {
    return const Optional.empty();
  }
  try {
    final payload = utf8.decode(
      base64Url.decode(base64Url.normalize(parts[1])),
    );
    return switch (readJsonObject(payload)) {
      Present(value: {'userId': final String id} || {'sub': final String id})
          when _validId.hasMatch(id) =>
        Optional.of(id),
      _ => const Optional.empty(),
    };
  } on FormatException {
    return const Optional.empty();
  }
}
