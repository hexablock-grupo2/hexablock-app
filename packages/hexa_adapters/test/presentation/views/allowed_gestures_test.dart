import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/merge/merge_gesture_mapper.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/variant_fixtures.dart';

void main() {
  const degree = Swipe.sixthOfATurn / 60;

  group('AllowedGestures', () {
    test('should_be_unknown_when_nothing_was_asked', () {
      // Arrange
      const gestures = AllowedGestures();

      // Act
      final answers = [
        gestures.answerTo(const TapCell(0, 0)),
        gestures.answerTo(const PlaceTrayItem(0, 0, 0)),
        gestures.answerTo(const Swipe.sixth(0)),
      ];

      // Assert
      expect(answers, everyElement(GestureAnswer.unknown));
    });

    test('should_answer_each_gesture_when_they_were_asked', () {
      // Arrange
      final gestures = AllowedGestures(
        allowed: {const PlaceTrayItem(0, 0, 0)},
        refused: {const PlaceTrayItem(0, 1, 0)},
      );

      // Act
      final answers = [
        gestures.answerTo(const PlaceTrayItem(0, 0, 0)),
        gestures.answerTo(const PlaceTrayItem(0, 1, 0)),
        gestures.answerTo(const PlaceTrayItem(1, 0, 0)),
      ];

      // Assert
      expect(answers, [
        GestureAnswer.allowed,
        GestureAnswer.refused,
        GestureAnswer.unknown,
      ]);
    });

    test('should_match_the_nearest_direction_when_a_swipe_is_asked', () {
      // Arrange: south-east is allowed, east and west are refused
      final gestures = AllowedGestures(
        allowed: {const Swipe.sixth(1)},
        refused: {const Swipe.sixth(0), const Swipe.sixth(3)},
      );

      // Act
      final answers = [
        for (final degrees in [31, 60, 89, 151, 209, -29, 359, 120])
          gestures.answerTo(Swipe(degrees * degree)),
      ];

      // Assert
      expect(answers, [
        GestureAnswer.allowed,
        GestureAnswer.allowed,
        GestureAnswer.allowed,
        GestureAnswer.refused,
        GestureAnswer.refused,
        GestureAnswer.refused,
        GestureAnswer.refused,
        GestureAnswer.unknown,
      ]);
    });

    test('should_be_unknown_when_a_swipe_has_no_direction', () {
      // Arrange
      final gestures = AllowedGestures(allowed: {const Swipe.sixth(0)});

      // Act
      final answer = gestures.answerTo(const Swipe(double.nan));

      // Assert
      expect(answer, GestureAnswer.unknown);
    });
  });

  group('Swipe.sixth', () {
    test('should_be_the_six_slides_in_order_when_played_in_hexa_merge', () {
      // Arrange
      const mapper = MergeGestureMapper();
      final state = mergeFixture().stateAfter(7, 0);

      // Act
      final slides = [
        for (var n = 0; n < 6; n++) mapper.toMove(Swipe.sixth(n), state),
      ];

      // Assert
      expect(slides, [
        for (final direction in HexDirection.values)
          Optional.of(Slide(direction)),
      ]);
    });
  });
}
