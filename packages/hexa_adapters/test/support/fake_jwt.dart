import 'dart:convert';

/// A token shaped like the ones of the API: a JWT that carries [claims]. The
/// signature is not real, because the app never checks it.
String fakeJwt(Map<String, Object?> claims) => [
  _part({'alg': 'HS256', 'typ': 'JWT'}),
  _part(claims),
  'signature',
].join('.');

String _part(Map<String, Object?> json) =>
    base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
