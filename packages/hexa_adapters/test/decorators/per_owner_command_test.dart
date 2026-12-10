import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

import '../support/in_memory_key_value_store.dart';
import '../support/expect_unreadable.dart';
import '../support/scripted_command.dart';

void main() {
  late InMemoryKeyValueStore device;
  late ProgressOwners owners;
  late List<String> built;
  late PerOwnerCommand<Ping, String> command;

  setUp(() {
    device = InMemoryKeyValueStore();
    owners = ProgressOwners(device);
    built = [];
    command = PerOwnerCommand(owners, (owner) {
      built.add(owner.id);
      return ScriptedCommand.answering(Success('answer of ${owner.id}'));
    });
  });

  group('PerOwnerCommand', () {
    test('should_run_the_use_case_of_the_owner_when_it_changes', () async {
      // Arrange
      await mustSucceed(owners.changeTo('id-ana'));
      final first = await command.execute(const Ping(1));
      await mustSucceed(owners.changeTo('id-bob'));

      // Act
      final second = await command.execute(const Ping(2));

      // Assert
      expect(valueOf(first), 'answer of id-ana');
      expect(valueOf(second), 'answer of id-bob');
    });

    test(
      'should_build_one_use_case_per_owner_when_run_several_times',
      () async {
        // Arrange
        await mustSucceed(owners.changeTo('id-ana'));

        // Act
        await Future.wait([
          command.execute(const Ping(1)),
          command.execute(const Ping(2)),
        ]);

        // Assert
        expect(built, ['id-ana']);
      },
    );

    test('should_fail_without_running_when_the_owner_cannot_be_read', () async {
      // Arrange
      device.failReads = true;

      // Act
      final result = await command.execute(const Ping(1));

      // Assert
      expect(errorOf(result), AdapterErrors.unreadableData);
      expect(built, isEmpty);
    });
  });
}
