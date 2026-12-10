import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/support.dart';

void main() {
  const colours = [TileColor.red, TileColor.blue, TileColor.green];
  const seed = 2026;
  const draws = 300;

  /// The next [count] stacks of a source built with [seed].
  List<ColorStack> drawFrom(int seed, {int count = draws}) {
    final source = SortStackSource(colours, FixedSeedRandom(seed));
    return [for (var i = 0; i < count; i++) valueOf(source.next())];
  }

  /// How many times the colour changes from one chip to the next.
  int colourChangesIn(List<TileColor> chips) {
    var changes = 0;
    for (var i = 1; i < chips.length; i++) {
      if (chips[i] != chips[i - 1]) {
        changes++;
      }
    }
    return changes;
  }

  group('SortStackSource', () {
    // APP-05 sort_stack_source #01
    test('should_offer_two_to_four_chips_in_level_colours_when_seeded', () {
      // Arrange
      final stacks = drawFrom(seed);

      // Act
      final sizes = stacks.map(chipCount).toSet();
      final used = stacks.expand(chipsOf).toSet();

      // Assert
      expect(sizes, {2, 3, 4});
      expect(used, colours.toSet());
    });

    // APP-05 sort_stack_source #02
    test('should_offer_one_colour_on_top_and_at_most_one_under_it_when_seeded', () {
      // Arrange
      final stacks = drawFrom(seed);

      // Act
      final changes = [
        for (final stack in stacks) colourChangesIn(chipsOf(stack)),
      ];

      // Assert: a stack is one run, or a run of the second colour then the top
      expect(changes, everyElement(lessThanOrEqualTo(1)));
      expect(changes.where((count) => count == 1), isNotEmpty);
      expect(changes.where((count) => count == 0), isNotEmpty);
    });

    // APP-05 sort_stack_source #03
    test('should_use_only_the_level_colours_when_the_level_has_two', () {
      // Arrange
      final source = SortStackSource(const [
        TileColor.purple,
        TileColor.yellow,
      ], FixedSeedRandom(seed));

      // Act
      final used = {
        for (var i = 0; i < draws; i++) ...chipsOf(valueOf(source.next())),
      };

      // Assert
      expect(used, {TileColor.purple, TileColor.yellow});
    });

    // APP-05 sort_stack_source #04
    test('should_offer_same_stacks_when_seed_is_same', () {
      // Arrange
      final first = drawFrom(seed, count: 50);

      // Act
      final second = drawFrom(seed, count: 50);

      // Assert
      expect(first, second);
    });

    // APP-05 sort_stack_source #05
    test('should_offer_different_stacks_when_seeds_differ', () {
      // Arrange
      final first = drawFrom(1, count: 50);

      // Act
      final second = drawFrom(2, count: 50);

      // Assert
      expect(first, isNot(second));
    });

    // APP-05 sort_stack_source #06
    test('should_never_run_out_when_stacks_are_drawn', () {
      // Arrange
      final source = SortStackSource(colours, FixedSeedRandom(seed));

      // Act
      final exhaustedAtStart = source.isExhausted();
      final stacks = [for (var i = 0; i < draws; i++) source.next()];

      // Assert
      expect(exhaustedAtStart, isFalse);
      expect(stacks.every((stack) => stack.isPresent), isTrue);
      expect(source.isExhausted(), isFalse);
    });

    // APP-05 sort_stack_source #07
    test('should_refuse_to_build_when_no_colour_is_given', () {
      // Arrange
      SortStackSource build() =>
          SortStackSource(const [], FixedSeedRandom(seed));

      // Act and assert
      expect(build, throwsArgumentError);
    });
  });
}
