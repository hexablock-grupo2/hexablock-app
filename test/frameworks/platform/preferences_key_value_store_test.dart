import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/platform/preferences_key_value_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/results.dart';
import 'key_value_store_contract.dart';

/// Keeps the texts in memory, like the plugin does between two calls.
class _MemoryPreferences implements SharedPreferencesAsync {
  final Map<String, String> data = {};

  @override
  Future<String?> getString(String key) async => data[key];

  @override
  Future<void> setString(String key, String value) async => data[key] = value;

  @override
  Future<void> remove(String key) async => data.remove(key);

  @override
  Future<Set<String>> getKeys({Set<String>? allowList}) async =>
      data.keys.toSet();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fails every call, like a device with no space or a broken plugin.
class _BrokenPreferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw PlatformException(code: 'broken');
}

void main() {
  group('PreferencesKeyValueStore', () {
    keyValueStoreContract(
      create: () => PreferencesKeyValueStore(_MemoryPreferences()),
      createBroken: () => PreferencesKeyValueStore(_BrokenPreferences()),
    );

    test('should_read_back_the_text_when_the_store_is_created_again', () async {
      // Arrange
      final preferences = _MemoryPreferences();
      await PreferencesKeyValueStore(preferences).write('key', 'text');

      // Act
      final read = valueOf(
        await PreferencesKeyValueStore(preferences).read('key'),
      );

      // Assert
      expect(read, const Optional.of('text'));
    });
  });
}
