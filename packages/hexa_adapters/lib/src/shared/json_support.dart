import 'dart:convert';

import 'package:hexa_common/hexa_common.dart';

import 'json_map.dart';

// Steps shared by the classes that read JSON. Not exported: only this
// package uses them.
//
// What comes from a file or from the server may be anything, so reading never
// throws: it answers empty when the JSON is not what was expected.

/// The JSON object written in [text], or empty when it is not one.
Optional<JsonMap> readJsonObject(String text) {
  try {
    return switch (jsonDecode(text)) {
      final JsonMap json => Optional.of(json),
      _ => const Optional.empty(),
    };
  } on FormatException {
    return const Optional.empty();
  }
}

/// Each of [items] read with [readOne], or empty when any of them cannot be
/// read: half a list is not the list that was saved.
Optional<List<T>> readEach<T extends Object>(
  Iterable<dynamic> items,
  Optional<T> Function(dynamic item) readOne,
) {
  final all = <T>[];
  for (final item in items) {
    switch (readOne(item)) {
      case Present(:final value):
        all.add(value);
      case Empty():
        // Not `const`: it would be an `Empty<Never>` (see readOptionalField).
        return Optional<List<T>>.empty();
    }
  }
  return Optional.of(all);
}

/// Whether the field [key] of [json] is missing, null or a `T`: an optional
/// field of another type is not what was expected either.
bool isMissingOr<T extends Object>(JsonMap json, String key) =>
    switch (json[key]) {
      null => true,
      T() => true,
      _ => false,
    };

/// The field [key] of [json] as a `T`, or empty when it is missing, null or
/// of another type (see [isMissingOr]).
///
/// The empty one is not `const`: a constant cannot use the type parameter `T`,
/// and `const Optional.empty()` would be an `Empty<Never>` here.
Optional<T> readOptionalField<T extends Object>(JsonMap json, String key) =>
    switch (json[key]) {
      final T value => Optional.of(value),
      _ => Optional<T>.empty(),
    };
