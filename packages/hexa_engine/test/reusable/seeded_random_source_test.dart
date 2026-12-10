import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_variant.dart';

/// The generator of a session built with [seed]: the engine's own
/// `SeededRandomSource`, reached through the factory like any variant does.
IRandomSource generatorFor(int seed) {
  final factory = PebbleFactory();
  factory.createSession(seed, DateTime.utc(2026, 12, 10));
  return factory.lastRandom!;
}

void main() {
  group('SeededRandomSource', () {
    test('should_produce_same_sequence_when_seed_is_same', () {
      // Arrange
      final first = generatorFor(1234);
      final second = generatorFor(1234);

      // Act
      final firstNumbers = [for (var i = 0; i < 50; i++) first.nextInt(1000)];
      final secondNumbers = [for (var i = 0; i < 50; i++) second.nextInt(1000)];

      // Assert
      expect(secondNumbers, firstNumbers);
    });

    test('should_produce_different_sequence_when_seed_is_different', () {
      // Arrange
      final first = generatorFor(1);
      final second = generatorFor(2);

      // Act
      final firstNumbers = [for (var i = 0; i < 20; i++) first.nextInt(1000)];
      final secondNumbers = [for (var i = 0; i < 20; i++) second.nextInt(1000)];

      // Assert
      expect(secondNumbers, isNot(firstNumbers));
    });

    test('should_produce_known_sequence_when_seed_is_42', () {
      // Arrange
      final random = generatorFor(42);

      // Act
      final numbers = [for (var i = 0; i < 8; i++) random.nextInt(100)];

      // Assert
      expect(numbers, [31, 47, 58, 15, 55, 33, 39, 33]);
    });

    test('should_produce_known_sequence_when_seed_is_1', () {
      // Arrange
      final random = generatorFor(1);

      // Act
      final numbers = [for (var i = 0; i < 8; i++) random.nextInt(100)];

      // Assert
      expect(numbers, [68, 88, 60, 94, 32, 3, 81, 9]);
    });

    test('should_produce_known_values_when_range_is_large', () {
      // Arrange
      final random = generatorFor(42);

      // Act
      final numbers = [for (var i = 0; i < 4; i++) random.nextInt(1000000)];

      // Assert
      expect(numbers, [355431, 18347, 557058, 46015]);
    });

    test('should_produce_known_sequence_when_seed_is_zero', () {
      // Arrange
      final random = generatorFor(0);

      // Act
      final numbers = [for (var i = 0; i < 8; i++) random.nextInt(100)];

      // Assert
      expect(numbers, [72, 61, 93, 20, 50, 30, 11, 30]);
    });

    test('should_use_a_fixed_value_when_seed_is_zero', () {
      // Arrange
      final random = generatorFor(0) as IRandomSeeded;

      // Act
      final seed = random.seed();

      // Assert
      expect(seed, isNot(0));
    });

    test('should_use_only_the_lowest_32_bits_when_seed_is_larger', () {
      // Arrange
      final small = generatorFor(5);
      final large = generatorFor(0x100000000 + 5);

      // Act
      final smallNumbers = [for (var i = 0; i < 8; i++) small.nextInt(100)];
      final largeNumbers = [for (var i = 0; i < 8; i++) large.nextInt(100)];

      // Assert
      expect(largeNumbers, smallNumbers);
      expect(largeNumbers, [44, 28, 96, 34, 80, 58, 2, 48]);
    });

    test('should_accept_a_negative_seed_when_seed_is_below_zero', () {
      // Arrange
      final random = generatorFor(-1);

      // Act
      final numbers = [for (var i = 0; i < 8; i++) random.nextInt(100)];

      // Assert
      expect(numbers, [82, 6, 66, 33, 64, 87, 67, 58]);
    });

    test('should_give_zero_when_maximum_is_one', () {
      // Arrange
      final random = generatorFor(42);

      // Act
      final numbers = [for (var i = 0; i < 10; i++) random.nextInt(1)];

      // Assert
      expect(numbers, everyElement(0));
    });

    test(
      'should_stay_in_range_and_reach_every_value_when_drawing_many_times',
      () {
        // Arrange
        final random = generatorFor(99);

        // Act
        final numbers = [for (var i = 0; i < 600; i++) random.nextInt(6)];

        // Assert
        expect(numbers.every((n) => n >= 0 && n < 6), isTrue);
        expect(numbers.toSet(), {0, 1, 2, 3, 4, 5});
      },
    );

    test('should_accept_the_largest_maximum_when_it_is_2_pow_32_minus_1', () {
      // Arrange
      final random = generatorFor(42);

      // Act
      final numbers = [for (var i = 0; i < 2; i++) random.nextInt(0xFFFFFFFF)];

      // Assert
      expect(numbers, [11355431, 2836018347]);
    });

    test('should_draw_again_when_the_number_falls_in_the_uneven_tail', () {
      // Arrange
      // With this seed the first number is in the tail that is not a whole
      // round of the maximum, so it is skipped; the second one is returned.
      final random = generatorFor(12962);

      // Act
      final number = random.nextInt(0xC0000000);

      // Assert
      expect(number, 497770316);
    });

    test('should_throw_when_max_is_below_one', () {
      // Arrange
      final random = generatorFor(42);

      // Act
      void zero() => random.nextInt(0);
      void negative() => random.nextInt(-3);

      // Assert
      expect(zero, throwsArgumentError);
      expect(negative, throwsArgumentError);
    });

    test('should_throw_when_max_is_above_2_pow_32_minus_1', () {
      // Arrange
      final random = generatorFor(42);

      // Act
      void act() => random.nextInt(0x100000000);

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_report_the_starting_seed_when_nothing_was_drawn', () {
      // Arrange
      final random = generatorFor(42) as IRandomSeeded;

      // Act
      final seed = random.seed();

      // Assert
      expect(seed, 42);
    });

    test('should_report_the_state_after_a_draw_when_a_number_was_taken', () {
      // Arrange
      final random = generatorFor(42);

      // Act
      random.nextInt(100);
      random.nextInt(100);

      // Assert
      expect((random as IRandomSeeded).seed(), 2836018348);
    });

    test(
      'should_continue_the_sequence_when_a_new_generator_starts_from_the_seed',
      () {
        // Arrange
        final original = generatorFor(77);
        for (var i = 0; i < 10; i++) {
          original.nextInt(1000);
        }
        final continued = generatorFor((original as IRandomSeeded).seed());

        // Act
        final originalNext = [
          for (var i = 0; i < 10; i++) original.nextInt(1000),
        ];
        final continuedNext = [
          for (var i = 0; i < 10; i++) continued.nextInt(1000),
        ];

        // Assert
        expect(continuedNext, originalNext);
      },
    );
  });
}
