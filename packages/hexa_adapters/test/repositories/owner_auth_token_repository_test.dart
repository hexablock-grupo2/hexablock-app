import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/fake_jwt.dart';
import '../support/in_memory_key_value_store.dart';

void main() {
  late InMemoryKeyValueStore device;
  late InMemorySecureKeyValueStore secrets;
  late SecureAuthTokenRepository plain;
  late ProgressOwners owners;
  late OwnerAuthTokenRepository repository;

  final ana = AuthTokens(
    accessToken: fakeJwt({'userId': 'id-ana'}),
    refreshToken: 'refresh-ana',
  );
  final bob = AuthTokens(
    accessToken: fakeJwt({'userId': 'id-bob'}),
    refreshToken: 'refresh-bob',
  );

  setUp(() {
    device = InMemoryKeyValueStore();
    secrets = InMemorySecureKeyValueStore();
    plain = SecureAuthTokenRepository(secrets);
    owners = ProgressOwners(device);
    repository = OwnerAuthTokenRepository(plain, owners);
  });

  group('OwnerAuthTokenRepository', () {
    test('should_save_tokens_and_owner_when_an_account_logs_in', () async {
      // Arrange

      // Act
      final stored = await repository.store(ana);

      // Assert
      expect(stored.isSuccess, isTrue);
      expect(valueOf(await plain.current()), Optional.of(ana));
      expect(valueOf(await owners.current()).id, 'id-ana');
      expect(await repository.isAuthenticated(), isTrue);
    });

    test('should_keep_the_owner_when_the_player_logs_out', () async {
      // Arrange
      await mustSucceed(repository.store(ana));

      // Act
      final cleared = await repository.clear();

      // Assert
      expect(cleared.isSuccess, isTrue);
      expect(await repository.isAuthenticated(), isFalse);
      expect(valueOf(await owners.current()).id, 'id-ana');
    });

    test('should_save_nothing_when_the_tokens_name_no_account', () async {
      // Arrange
      const opaque = AuthTokens(accessToken: 'a', refreshToken: 'r');

      // Act
      final stored = await repository.store(opaque);

      // Assert
      expect(errorOf(stored), AdapterErrors.invalidResponse);
      expect(secrets.texts, isEmpty);
      expect(device.texts, isEmpty);
    });

    test('should_not_change_the_owner_when_the_tokens_are_not_saved', () async {
      // Arrange
      await mustSucceed(repository.store(ana));
      secrets.failWrites = true;

      // Act
      final stored = await repository.store(bob);

      // Assert
      expect(errorOf(stored), const AppError.storageUnavailable());
      expect(valueOf(await owners.current()).id, 'id-ana');
      expect(await repository.isAuthenticated(), isTrue);
    });

    test('should_answer_not_logged_in_when_the_owner_is_not_saved', () async {
      // Arrange
      await mustSucceed(repository.store(ana));
      device.failWrites = true;

      // Act
      final stored = await repository.store(bob);

      // Assert
      expect(errorOf(stored), const AppError.storageUnavailable());
      expect(await repository.isAuthenticated(), isFalse);
      expect(valueOf(await owners.current()).id, 'id-ana');
    });
  });
}
