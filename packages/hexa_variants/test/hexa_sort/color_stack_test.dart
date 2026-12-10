import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/support.dart';

void main() {
  const red = TileColor.red;
  const blue = TileColor.blue;

  group('ColorStack', () {
    test('should_refuse_to_build_when_it_has_no_chips', () {
      // Arrange
      ColorStack build() => ColorStack(const []);

      // Act and assert
      expect(build, throwsArgumentError);
    });

    test(
      'should_show_the_last_chip_on_top_when_the_stack_has_mixed_colours',
      () {
        // Arrange
        final stack = ColorStack(const [blue, red, red]);

        // Act
        final top = stack.topColor();
        final run = stack.topRun();

        // Assert
        expect(top, red);
        expect(run, 2);
      },
    );

    test(
      'should_count_the_whole_stack_when_every_chip_has_the_same_colour',
      () {
        // Arrange
        final stack = ColorStack.of(blue, 4);

        // Act
        final run = stack.topRun();

        // Assert
        expect(run, 4);
        expect(chipCount(stack), 4);
      },
    );

    test('should_add_chips_on_top_when_receiving_more', () {
      // Arrange
      final stack = ColorStack(const [blue, red]);

      // Act
      final received = stack.withOnTop(red, 2);

      // Assert
      expect(chipsOf(received), [blue, red, red, red]);
      expect(chipsOf(stack), [blue, red]);
    });

    test('should_keep_the_chips_below_when_the_top_ones_leave', () {
      // Arrange
      final stack = ColorStack(const [blue, blue, red, red]);

      // Act
      final rest = stack.withoutTop(2);

      // Assert
      expect(rest, Optional.of(ColorStack.of(blue, 2)));
    });

    test('should_answer_empty_when_every_chip_leaves', () {
      // Arrange
      final stack = ColorStack.of(red, 3);

      // Act
      final exact = stack.withoutTop(3);
      final more = stack.withoutTop(5);

      // Assert
      expect(exact.isPresent, isFalse);
      expect(more.isPresent, isFalse);
    });

    test('should_be_equal_when_the_chips_are_the_same_in_the_same_order', () {
      // Arrange
      final stack = ColorStack(const [blue, red]);

      // Act
      final equal = stack == ColorStack(const [blue, red]);

      // Assert
      expect(equal, isTrue);
      expect(stack, isNot(ColorStack(const [red, blue])));
      expect(stack, isNot(ColorStack(const [blue, red, red])));
    });
  });
}
