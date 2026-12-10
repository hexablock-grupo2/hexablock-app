import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/frameworks/platform/secure_storage_key_value_store.dart';

import '../../support/results.dart';
import 'key_value_store_contract.dart';

/// Fails every call, like a Keystore that cannot unwrap its key.
class _BrokenSecureStorage implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw PlatformException(code: 'broken');
}

void main() {
  group('SecureStorageKeyValueStore', () {
    keyValueStoreContract(
      create: () {
        FlutterSecureStorage.setMockInitialValues({});
        return const SecureStorageKeyValueStore();
      },
      createBroken: () => SecureStorageKeyValueStore(_BrokenSecureStorage()),
    );

    test(
      'should_stay_logged_in_when_the_tokens_are_read_after_a_restart',
      () async {
        // Arrange
        FlutterSecureStorage.setMockInitialValues({});
        const tokens = AuthTokens(
          accessToken: 'access',
          refreshToken: 'refresh',
        );
        valueOf(
          await SecureAuthTokenRepository(const SecureStorageKeyValueStore())
              .store(tokens),
        );

        // Act
        final authenticated = await SecureAuthTokenRepository(
          const SecureStorageKeyValueStore(),
        ).isAuthenticated();

        // Assert
        expect(authenticated, isTrue);
      },
    );
  });
}
