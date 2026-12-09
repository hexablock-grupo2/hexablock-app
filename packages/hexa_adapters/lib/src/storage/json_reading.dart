import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import '../shared/json_support.dart';
import 'key_value_store.dart';

// A step shared by the repositories. Not exported: only this package uses it.

/// The JSON object saved in [store] under [key], or empty when there is
/// none. It fails with [AdapterErrors.unreadableData] when the device cannot
/// read or the text is not a JSON object.
Future<Result<Optional<JsonMap>, AppError>> readSavedJson(
  IKeyValueStore store,
  String key,
) async => switch (await store.read(key)) {
  Failure(:final error) => Failure(error),
  Success(value: Empty()) => const Success(Optional.empty()),
  Success(value: Present(value: final text)) => switch (readJsonObject(text)) {
    Present(value: final json) => Success(Optional.of(json)),
    Empty() => const Failure(AdapterErrors.unreadableData),
  },
};
