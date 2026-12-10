import 'dart:async';

import 'package:hexa_adapters/src/shared/serial_queue.dart';
import 'package:test/test.dart';

void main() {
  group('SerialQueue', () {
    test('should_start_the_next_action_when_the_one_before_ends', () async {
      // Arrange
      final queue = SerialQueue();
      final gate = Completer<void>();
      final log = <String>[];
      final first = queue.add(() async {
        await gate.future;
        log.add('first');
      });
      final second = queue.add(() async => log.add('second'));

      // Act
      gate.complete();
      await Future.wait([first, second]);

      // Assert
      expect(log, ['first', 'second']);
    });

    test('should_run_the_next_action_when_the_one_before_throws', () async {
      // Arrange
      final queue = SerialQueue();
      final broken = queue.add<int>(() async => throw StateError('broken'));
      final brokenEnds = expectLater(broken, throwsStateError);

      // Act
      final next = await queue.add(() async => 7);

      // Assert
      expect(next, 7);
      await brokenEnds;
    });
  });
}
