import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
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

    test(
      'should_answer_logged_in_when_tokens_were_saved_before_a_restart',
      () async {
        // Arrange
        await mustSucceed(repository.store(tokens));

        // Act
        final authenticated = await SecureAuthTokenRepository(store)
            .isAuthenticated();

        // Assert
        expect(authenticated, isTrue);
      },
    );

    test('should_answer_logged_in_when_tokens_are_stored_again', () async {
      // Arrange
      await mustSucceed(repository.store(tokens));

      // Act
      final stored = await repository.store(
        const AuthTokens(accessToken: 'access-2', refreshToken: 'refresh-2'),
      );

      // Assert
      expect(stored.isSuccess, isTrue);
      expect(await repository.isAuthenticated(), isTrue);
    });

    test(
      'should_answer_not_logged_in_when_cleared_after_storing_twice',
      () async {
        // Arrange
        await mustSucceed(repository.store(tokens));
        await mustSucceed(
          repository.store(
            const AuthTokens(
              accessToken: 'access-2',
              refreshToken: 'refresh-2',
            ),
          ),
        );

        // Act
        final cleared = await repository.clear();

        // Assert
        expect(cleared.isSuccess, isTrue);
        expect(await repository.isAuthenticated(), isFalse);
      },
    );

    test('should_answer_not_logged_in_when_tokens_were_cleared', () async {
      // Arrange
      await mustSucceed(repository.store(tokens));

      // Act
      final cleared = await repository.clear();

      // Assert
      expect(cleared.isSuccess, isTrue);
      expect(await repository.isAuthenticated(), isFalse);
      expect(store.texts, isEmpty);
    });

    test('should_answer_the_tokens_when_they_were_stored', () async {
      // Arrange
      await mustSucceed(repository.store(tokens));

      // Act
      final current = await SecureAuthTokenRepository(store).current();

      // Assert
      expect(valueOf(current), const Optional<AuthTokens>.of(tokens));
    });

    test('should_answer_no_tokens_when_nothing_is_saved', () async {
      // Arrange

      // Act
      final current = await repository.current();

      // Assert
      expect(valueOf(current), const Optional<AuthTokens>.empty());
    });

    test('should_answer_the_latest_tokens_when_stored_twice', () async {
      // Arrange
      const second = AuthTokens(
        accessToken: 'access-2',
        refreshToken: 'refresh-2',
      );
      await mustSucceed(repository.store(tokens));
      await mustSucceed(repository.store(second));

      // Act
      final current = await repository.current();

      // Assert
      expect(valueOf(current), const Optional<AuthTokens>.of(second));
    });

    test('should_answer_no_tokens_when_cleared', () async {
      // Arrange
      await mustSucceed(repository.store(tokens));
      await mustSucceed(repository.clear());

      // Act
      final current = await repository.current();

      // Assert
      expect(valueOf(current), const Optional<AuthTokens>.empty());
    });

    test('should_answer_no_tokens_when_saved_tokens_are_unreadable', () async {
      // Arrange
      await mustSucceed(repository.store(tokens));
      store.corruptAll('{broken');

      // Act
      final current = await repository.current();

      // Assert
      expect(valueOf(current), const Optional<AuthTokens>.empty());
    });

    test(
      'should_answer_no_tokens_when_saved_tokens_have_another_shape',
      () async {
        // Arrange
        await mustSucceed(repository.store(tokens));
        store.corruptAll('{"accessToken":"only-access"}');

        // Act
        final current = await repository.current();

        // Assert
        expect(valueOf(current), const Optional<AuthTokens>.empty());
      },
    );

    test('should_answer_no_tokens_when_device_cannot_read', () async {
      // Arrange
      await mustSucceed(repository.store(tokens));
      store.failReads = true;

      // Act
      final current = await repository.current();

      // Assert
      expect(valueOf(current), const Optional<AuthTokens>.empty());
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
        await mustSucceed(repository.store(tokens));
        store.corruptAll('{broken');

        // Act
        final authenticated = await repository.isAuthenticated();

        // Assert
        expect(authenticated, isFalse);
      },
    );

    test(
      'should_answer_not_logged_in_when_saved_tokens_have_another_shape',
      () async {
        // Arrange
        await mustSucceed(repository.store(tokens));
        store.corruptAll('{}');

        // Act
        final authenticated = await repository.isAuthenticated();

        // Assert
        expect(authenticated, isFalse);
      },
    );

    test('should_answer_not_logged_in_when_device_cannot_read', () async {
      // Arrange
      await mustSucceed(repository.store(tokens));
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
        await mustSucceed(repository.store(tokens));
        store.failWrites = true;

        // Act
        final cleared = await repository.clear();

        // Assert
        expect(errorOf(cleared), const AppError.storageUnavailable());
      },
    );
  });
}
