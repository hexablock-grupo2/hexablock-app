import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/in_memory_key_value_store.dart';

void main() {
  late InMemoryKeyValueStore device;
  late ProgressOwners owners;

  setUp(() {
    device = InMemoryKeyValueStore();
    owners = ProgressOwners(device);
  });

  group('ProgressOwners', () {
    test('should_answer_the_guest_when_nobody_ever_logged_in', () async {
      // Arrange

      // Act
      final owner = valueOf(await owners.current());

      // Assert
      expect(owner, const ProgressOwner.guest());
      expect(owner.keyPrefix, isEmpty);
    });

    test('should_share_the_guest_keys_when_the_account_is_the_first', () async {
      // Arrange
      await mustSucceed(owners.changeTo('id-ana'));

      // Act
      final owner = valueOf(await owners.current());

      // Assert
      expect(owner.id, 'id-ana');
      expect(owner.keyPrefix, isEmpty);
    });

    test('should_use_its_own_keys_when_the_account_is_not_the_first', () async {
      // Arrange
      await mustSucceed(owners.changeTo('id-ana'));
      await mustSucceed(owners.changeTo('id-bob'));

      // Act
      final owner = valueOf(await owners.current());

      // Assert
      expect(owner.id, 'id-bob');
      expect(owner.keyPrefix, 'account.id-bob.');
    });

    test('should_keep_the_guest_keys_when_the_first_account_returns', () async {
      // Arrange
      await mustSucceed(owners.changeTo('id-ana'));
      await mustSucceed(owners.changeTo('id-bob'));
      await mustSucceed(owners.changeTo('id-ana'));

      // Act
      final owner = valueOf(await ProgressOwners(device).current());

      // Assert
      expect(owner, const ProgressOwner.account('id-ana', isFirst: true));
    });

    test('should_fail_when_the_record_is_damaged', () async {
      // Arrange
      await mustSucceed(owners.changeTo('id-ana'));
      device.corruptAll('{"current": 1}');

      // Act
      final current = await owners.current();

      // Assert
      expectUnreadable(current);
      expect(device.texts['progress-owner'], '{"current": 1}');
    });

    test(
      'should_repair_the_record_when_an_account_changes_a_damaged_one',
      () async {
        // Arrange
        await mustSucceed(owners.changeTo('id-ana'));
        device.corruptAll('{broken');

        // Act
        await mustSucceed(owners.changeTo('id-bob'));

        // Assert
        final owner = valueOf(await owners.current());
        expect(owner, const ProgressOwner.account('id-bob', isFirst: false));
        expect(owner.keyPrefix, 'account.id-bob.');
      },
    );

    test(
      'should_give_no_account_the_guest_keys_when_the_record_was_repaired',
      () async {
        // Arrange
        await mustSucceed(owners.changeTo('id-ana'));
        device.corruptAll('{broken');
        await mustSucceed(owners.changeTo('id-bob'));

        // Act
        await mustSucceed(owners.changeTo('id-ana'));

        // Assert
        expect(valueOf(await owners.current()).keyPrefix, 'account.id-ana.');
      },
    );

    test(
      'should_fail_and_overwrite_nothing_when_the_device_cannot_read',
      () async {
        // Arrange
        await mustSucceed(owners.changeTo('id-ana'));
        final saved = device.texts['progress-owner'];
        device.failReads = true;

        // Act
        final changed = await owners.changeTo('id-bob');

        // Assert
        expectUnreadable(changed);
        expect(device.texts['progress-owner'], saved);
      },
    );

    test('should_keep_the_owner_when_the_device_cannot_write', () async {
      // Arrange
      await mustSucceed(owners.changeTo('id-ana'));
      device.failWrites = true;

      // Act
      final changed = await owners.changeTo('id-bob');

      // Assert
      expect(errorOf(changed), const AppError.storageUnavailable());
      expect(valueOf(await owners.current()).id, 'id-ana');
    });

    test('should_not_show_the_account_when_the_owner_is_printed', () {
      // Arrange
      const owner = ProgressOwner.account('id-ana', isFirst: true);

      // Act
      final text = '$owner';

      // Assert
      expect(text, isNot(contains('id-ana')));
    });
  });

  group('OwnedKeyValueStore', () {
    const ana = ProgressOwner.account('id-ana', isFirst: true);
    const bob = ProgressOwner.account('id-bob', isFirst: false);

    test(
      'should_keep_the_texts_of_each_owner_apart_when_keys_repeat',
      () async {
        // Arrange
        final ofAna = OwnedKeyValueStore.of(device, ana);
        final ofBob = OwnedKeyValueStore.of(device, bob);
        await mustSucceed(ofAna.write('key', 'ana'));
        await mustSucceed(ofBob.write('key', 'bob'));

        // Act
        await mustSucceed(ofBob.delete('key'));

        // Assert
        expect(valueOf(await ofAna.read('key')), const Optional.of('ana'));
        expect(
          valueOf(await ofBob.read('key')),
          const Optional<String>.empty(),
        );
      },
    );

    test('should_list_only_its_own_keys_when_the_owner_has_a_prefix', () async {
      // Arrange
      await mustSucceed(device.write('progress.hexa-lines', 'ana'));
      final ofBob = OwnedKeyValueStore.of(device, bob);
      await mustSucceed(ofBob.write('progress.hexa-fit', 'bob'));

      // Act
      final keys = valueOf(await ofBob.keys());

      // Assert
      expect(keys, ['progress.hexa-fit']);
    });

    test(
      'should_not_load_other_accounts_when_the_owner_has_no_prefix',
      () async {
        // Arrange
        final ofBob = LocalProgressRepository(
          OwnedKeyValueStore.of(device, bob),
        );
        await mustSucceed(
          ofBob.save(PlayerProgress.empty(const GameId('hexa-fit'))),
        );
        final ofAna = LocalProgressRepository(
          OwnedKeyValueStore.of(device, ana),
        );

        // Act
        final all = valueOf(await ofAna.loadAll());

        // Assert
        expect(all, isEmpty);
      },
    );

    test('should_follow_the_owner_when_another_account_logs_in', () async {
      // Arrange
      final store = OwnedKeyValueStore.ofCurrent(device, owners);
      await mustSucceed(owners.changeTo('id-ana'));
      await mustSucceed(store.write('key', 'ana'));

      // Act
      await mustSucceed(owners.changeTo('id-bob'));
      final text = valueOf(await store.read('key'));

      // Assert
      expect(text, const Optional<String>.empty());
    });

    test('should_fail_when_the_device_cannot_read', () async {
      // Arrange
      final store = OwnedKeyValueStore.ofCurrent(device, owners);
      device.failReads = true;

      // Act
      final results = [
        await store.read('key'),
        await store.write('key', 'text'),
        await store.delete('key'),
        await store.keys(),
        await OwnedKeyValueStore.of(device, bob).keys(),
      ];

      // Assert
      expect(results.map(errorOf), everyElement(AdapterErrors.unreadableData));
      expect(device.texts, isEmpty);
    });
  });
}
