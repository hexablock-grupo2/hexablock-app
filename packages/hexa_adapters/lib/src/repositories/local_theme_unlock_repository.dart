import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/adapter_errors.dart';
import '../shared/json_map.dart';
import '../storage/json_reading.dart';
import '../storage/key_value_store.dart';

/// Keeps the ids of themes the player has unlocked on the device (Repository).
final class LocalThemeUnlockRepository implements IThemeUnlockRepository {
  LocalThemeUnlockRepository(this._store);

  static const String _key = 'unlocked_themes';

  final IKeyValueStore _store;

  @override
  @useResult
  Future<Result<Set<String>, AppError>> loadUnlocked() async =>
      switch (await readSavedJson(_store, _key)) {
        Failure(:final error) => Failure(error),
        Success(value: Empty()) => const Success(<String>{}),
        Success(value: Present(value: final json)) => _read(json),
      };

  @override
  @useResult
  Future<Result<void, AppError>> saveUnlocked(Set<String> themeIds) =>
      _store.write(_key, jsonEncode({'unlocked': themeIds.toList()}));

  static Result<Set<String>, AppError> _read(JsonMap json) {
    final raw = json['unlocked'];
    if (raw is! List<dynamic>) {
      return const Failure(AdapterErrors.unreadableData);
    }
    final ids = <String>{};
    for (final item in raw) {
      if (item is! String) {
        return const Failure(AdapterErrors.unreadableData);
      }
      if (item.isNotEmpty) {
        ids.add(item);
      }
    }
    return Success(Set.unmodifiable(ids));
  }
}
