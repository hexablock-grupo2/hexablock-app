import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

void main() {
  const id = LevelId('hexa-sort-1');

  SortLevelBuilder validBuilder() =>
      SortLevelBuilder(id)
          .withRadius(2)
          .withGoals(3)
          .withColors(const [TileColor.red, TileColor.blue]);

  /// The level, or the reason the builder gave.
  Result<SortLevel, InvalidLevel> build(SortLevelBuilder builder) =>
      builder.build();

  InvalidLevel invalidBecause(Result<SortLevel, InvalidLevel> result) =>
      switch (result) {
        Failure(:final error) => error,
        Success() => fail('The level is valid, but it should not be'),
      };

  group('SortLevelBuilder', () {
    // APP-05 sort_level #01
    test('should_build_the_level_when_data_is_valid', () {
      // Arrange
      final builder = validBuilder();

      // Act
      final result = build(builder);

      // Assert
      final level = switch (result) {
        Success(:final value) => value,
        Failure(:final error) => fail('Invalid: ${error.message}'),
      };
      expect(level.id, id);
      expect(level.radius, 2);
      expect(level.goals, 3);
      expect(level.colors, [TileColor.red, TileColor.blue]);
    });

    // APP-05 sort_level #02
    test('should_use_radius_two_and_one_goal_when_they_are_not_given', () {
      // Arrange
      final builder = SortLevelBuilder(id)
          .withColors(const [TileColor.red, TileColor.green]);

      // Act
      final result = build(builder);

      // Assert
      final level = switch (result) {
        Success(:final value) => value,
        Failure(:final error) => fail('Invalid: ${error.message}'),
      };
      expect(level.radius, 2);
      expect(level.goals, 1);
    });

    // APP-05 sort_level #03
    test('should_count_a_colour_once_when_it_is_given_twice', () {
      // Arrange
      final builder = validBuilder().withColors(const [
        TileColor.red,
        TileColor.blue,
        TileColor.red,
      ]);

      // Act
      final result = build(builder);

      // Assert
      final level = switch (result) {
        Success(:final value) => value,
        Failure(:final error) => fail('Invalid: ${error.message}'),
      };
      expect(level.colors, [TileColor.red, TileColor.blue]);
    });

    // APP-05 sort_level #04
    test('should_fail_with_invalid_level_when_radius_is_invalid', () {
      // Arrange
      final builder = validBuilder().withRadius(0);

      // Act
      final result = build(builder);

      // Assert
      expect(
        invalidBecause(result),
        const InvalidLevel('hexa-sort-1: radius must be 1 or more'),
      );
    });

    // APP-05 sort_level #05
    test('should_fail_with_invalid_level_when_goals_is_invalid', () {
      // Arrange
      final builder = validBuilder().withGoals(0);

      // Act
      final result = build(builder);

      // Assert
      expect(
        invalidBecause(result),
        const InvalidLevel('hexa-sort-1: needs at least one goal'),
      );
    });

    // APP-05 sort_level #06
    test('should_fail_with_invalid_level_when_colors_is_invalid', () {
      // Arrange
      final noColours = validBuilder().withColors(const []);
      final oneColour = validBuilder().withColors(const [TileColor.red]);
      final repeated = validBuilder().withColors(const [
        TileColor.red,
        TileColor.red,
      ]);

      // Act
      final results = [noColours, oneColour, repeated].map(build);

      // Assert
      expect(
        results.map(invalidBecause),
        everyElement(
          const InvalidLevel('hexa-sort-1: needs at least two colours'),
        ),
      );
    });

    // APP-05 sort_level #07
    test('should_fail_with_invalid_level_when_nothing_was_filled_in', () {
      // Arrange
      final builder = SortLevelBuilder(id);

      // Act
      final result = build(builder);

      // Assert: the defaults are valid, but a level needs its colours
      expect(
        invalidBecause(result),
        const InvalidLevel('hexa-sort-1: needs at least two colours'),
      );
    });
  });

  group('InvalidLevel', () {
    // APP-05 sort_level #08
    test('should_be_equal_when_the_message_is_the_same', () {
      // Arrange
      const first = InvalidLevel('a level is invalid');
      const second = InvalidLevel('a level is invalid');
      const other = InvalidLevel('another problem');

      // Act
      final sameHash = first.hashCode == second.hashCode;

      // Assert
      expect(first, second);
      expect(sameHash, isTrue);
      expect(first, isNot(other));
      expect(first.toString(), contains('a level is invalid'));
    });
  });
}
