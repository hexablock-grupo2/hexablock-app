import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/in_memory_key_value_store.dart';

void main() {
  const tokens = AuthTokens(accessToken: 'access-1', refreshToken: 'refresh-1');

  late InMemorySecureKeyValueStore store;
  late SecureAuthTokenRepository repository;

  setUp(() {
    store = InMemorySecureKeyValueStore();
    repository = SecureAuthTokenRepository(store);
  });

  group('SecureAuthTokenRepository', () {
    test('should_answer_not_logged_in_when_nothing_is_saved', () async {
      // Arrange

      // Act
      final authenticated = await repository.isAuthenticated();

      // Assert
      expect(authenticated, isFalse);
    });

    test('should_return_saved_tokens_when_read_after_save', () async {
      // Arrange
      expect((await repository.store(tokens)).isSuccess, isTrue);

      // Act
      final authenticated = await SecureAuthTokenRepository(store)
          .isAuthenticated();

      // Assert
      expect(authenticated, isTrue);
    });

    test('should_save_both_tokens_as_one_value_when_stored', () async {
      // Arrange

      // Act
      final stored = await repository.store(tokens);

      // Assert
      expect(stored.isSuccess, isTrue);
      expect(store.texts, hasLength(1));
      expect(store.texts.values.single, contains('access-1'));
      expect(store.texts.values.single, contains('refresh-1'));
    });

    test('should_replace_the_tokens_when_stored_again', () async {
      // Arrange
      expect((await repository.store(tokens)).isSuccess, isTrue);

      // Act
      final stored = await repository.store(
        const AuthTokens(accessToken: 'access-2', refreshToken: 'refresh-2'),
      );

      // Assert
      expect(stored.isSuccess, isTrue);
      expect(store.texts, hasLength(1));
      expect(store.texts.values.single, contains('access-2'));
      expect(store.texts.values.single, isNot(contains('access-1')));
    });

    test('should_answer_not_logged_in_when_tokens_were_cleared', () async {
      // Arrange
      expect((await repository.store(tokens)).isSuccess, isTrue);

      // Act
      final cleared = await repository.clear();

      // Assert
      expect(cleared.isSuccess, isTrue);
      expect(await repository.isAuthenticated(), isFalse);
      expect(store.texts, isEmpty);
    });

    test('should_succeed_when_clearing_and_nothing_is_saved', () async {
      // Arrange

      // Act
      final cleared = await repository.clear();

      // Assert
      expect(cleared.isSuccess, isTrue);
    });

    test(
      'should_answer_not_logged_in_when_saved_tokens_are_unreadable',
      () async {
        // Arrange
        expect((await repository.store(tokens)).isSuccess, isTrue);
        store.corruptAll('{broken');

        // Act
        final authenticated = await repository.isAuthenticated();

        // Assert
        expect(authenticated, isFalse);
      },
    );

    test('should_answer_not_logged_in_when_one_token_is_missing', () async {
      // Arrange
      expect((await repository.store(tokens)).isSuccess, isTrue);
      store.corruptAll('{"accessToken": "access-1"}');

      // Act
      final authenticated = await repository.isAuthenticated();

      // Assert
      expect(authenticated, isFalse);
    });

    test('should_answer_not_logged_in_when_device_cannot_read', () async {
      // Arrange
      expect((await repository.store(tokens)).isSuccess, isTrue);
      store.failReads = true;

      // Act
      final authenticated = await repository.isAuthenticated();

      // Assert
      expect(authenticated, isFalse);
    });

    test(
      'should_fail_with_storage_unavailable_when_tokens_cannot_be_saved',
      () async {
        // Arrange
        store.failWrites = true;

        // Act
        final stored = await repository.store(tokens);

        // Assert
        expect(errorOf(stored), const AppError.storageUnavailable());
      },
    );

    test(
      'should_fail_with_storage_unavailable_when_tokens_cannot_be_cleared',
      () async {
        // Arrange
        expect((await repository.store(tokens)).isSuccess, isTrue);
        store.failWrites = true;

        // Act
        final cleared = await repository.clear();

        // Assert
        expect(errorOf(cleared), const AppError.storageUnavailable());
      },
    );
  });
}
