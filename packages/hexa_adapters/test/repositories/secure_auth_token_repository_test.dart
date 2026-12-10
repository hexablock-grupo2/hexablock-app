import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/in_memory_key_value_store.dart';

/// A store whose next read waits for the test: what it read is already old
/// when the read answers, as when another change comes in meanwhile.
final class _SlowReadStore extends InMemoryKeyValueStore
    implements ISecureKeyValueStore {
  Completer<void>? holdNextRead;

  @override
  Future<Result<Optional<String>, AppError>> read(String key) async {
    final answer = await super.read(key);
    final hold = holdNextRead;
    holdNextRead = null;
    await hold?.future;
    return answer;
  }
}

/// Lets every pending event of the test run.
Future<void> _settle() async {
  for (var turn = 0; turn < 20; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  const tokens = AuthTokens(accessToken: 'access-1', refreshToken: 'refresh-1');
  const second = AuthTokens(accessToken: 'access-2', refreshToken: 'refresh-2');

  late _SlowReadStore store;
  late SecureAuthTokenRepository repository;

  setUp(() {
    store = _SlowReadStore();
    repository = SecureAuthTokenRepository(store);
  });

  group('SecureAuthTokenRepository conditional changes', () {
    test(
      'should_replace_the_tokens_when_they_are_still_the_used_ones',
      () async {
        // Arrange
        await mustSucceed(repository.store(tokens));

        // Act
        final replaced = await repository.replaceIf(tokens, second);

        // Assert
        expect(valueOf(replaced), isTrue);
        expect(valueOf(await repository.current()), const Optional.of(second));
      },
    );

    test('should_keep_the_new_tokens_when_replacing_the_old_ones', () async {
      // Arrange
      await mustSucceed(repository.store(second));

      // Act
      final replaced = await repository.replaceIf(
        tokens,
        const AuthTokens(accessToken: 'access-3', refreshToken: 'refresh-3'),
      );

      // Assert
      expect(valueOf(replaced), isFalse);
      expect(valueOf(await repository.current()), const Optional.of(second));
    });

    test('should_not_save_when_nobody_is_logged_in', () async {
      // Arrange

      // Act
      final replaced = await repository.replaceIf(tokens, second);

      // Assert
      expect(valueOf(replaced), isFalse);
      expect(store.texts, isEmpty);
    });

    test(
      'should_not_bring_the_session_back_when_a_logout_comes_in_between',
      () async {
        // Arrange
        await mustSucceed(repository.store(tokens));
        final hold = store.holdNextRead = Completer<void>();
        final replacing = repository.replaceIf(tokens, second);
        await _settle();
        final clearing = repository.clear();

        // Act
        hold.complete();
        await replacing;
        await mustSucceed(clearing);

        // Assert
        expect(
          valueOf(await repository.current()),
          const Optional<AuthTokens>.empty(),
        );
      },
    );

    test('should_clear_the_tokens_when_they_are_still_the_used_ones', () async {
      // Arrange
      await mustSucceed(repository.store(tokens));

      // Act
      await mustSucceed(repository.clearIf(tokens));

      // Assert
      expect(store.texts, isEmpty);
    });

    test('should_keep_the_tokens_when_clearing_other_ones', () async {
      // Arrange
      await mustSucceed(repository.store(second));

      // Act
      await mustSucceed(repository.clearIf(tokens));

      // Assert
      expect(valueOf(await repository.current()), const Optional.of(second));
    });

    test('should_not_delete_a_new_login_when_it_comes_in_between', () async {
      // Arrange
      await mustSucceed(repository.store(tokens));
      final hold = store.holdNextRead = Completer<void>();
      final clearing = repository.clearIf(tokens);
      await _settle();
      final loggingIn = repository.store(second);

      // Act
      hold.complete();
      await mustSucceed(clearing);
      await mustSucceed(loggingIn);

      // Assert
      expect(valueOf(await repository.current()), const Optional.of(second));
    });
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
