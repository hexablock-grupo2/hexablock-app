import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_variants.dart';
import '../support/pebble_rig.dart';
import '../support/result_reading.dart';

void main() {
  const offBoard = PebbleMove(HexCoord(9, 9));

  group('CheckMovesUseCase', () {
    test('should_answer_in_order_when_many_moves_are_checked', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();
      rig.play([PebbleRig.first]);

      // Act
      final result = await rig.checkMoves.execute(
        const CheckMoves([
          PebbleRig.second,
          PebbleRig.first,
          offBoard,
          PebbleRig.third,
        ]),
      );

      // Assert
      expect(valueOf(result), [true, false, false, true]);
    });

    test('should_save_nothing_when_moves_are_checked', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();

      // Act
      final result = await rig.checkMoves.execute(
        const CheckMoves([PebbleRig.first, offBoard]),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.journal, isEmpty);
      expect(rig.sessions.session.current().moves, 0);
    });

    test('should_answer_nothing_when_no_move_is_asked', () async {
      // Arrange
      final rig = PebbleRig()..withSavedGame();

      // Act
      final result = await rig.checkMoves.execute(const CheckMoves([]));

      // Assert
      expect(valueOf(result), isEmpty);
    });

    test('should_fail_when_there_is_no_game_to_check_in', () async {
      // Arrange
      final rig = PebbleRig();

      // Act
      final result = await rig.checkMoves.execute(
        const CheckMoves([PebbleRig.first]),
      );

      // Assert
      expect(errorOf(result), const AppError.noActiveGame());
    });
  });
}
