import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

void main() {
  group('Optional', () {
    test('should_be_present_when_built_with_a_value', () {
      // Arrange
      const optional = Optional.of(7);

      // Act
      final present = optional.isPresent;

      // Assert
      expect(present, isTrue);
      expect(optional, isA<Present<int>>());
    });

    test('should_be_empty_when_built_empty', () {
      // Arrange
      const optional = Optional<int>.empty();

      // Act
      final present = optional.isPresent;

      // Assert
      expect(present, isFalse);
      expect(optional, isA<Empty<int>>());
    });

    test(
      'should_expose_value_when_read_with_a_switch_on_a_present_optional',
      () {
        // Arrange
        const Optional<String> optional = Optional.of('seven');

        // Act
        final text = switch (optional) {
          Present(:final value) => value,
          Empty() => 'none',
        };

        // Assert
        expect(text, 'seven');
      },
    );

    test(
      'should_use_fallback_when_read_with_a_switch_on_an_empty_optional',
      () {
        // Arrange
        const Optional<String> optional = Optional.empty();

        // Act
        final text = switch (optional) {
          Present(:final value) => value,
          Empty() => 'none',
        };

        // Assert
        expect(text, 'none');
      },
    );

    test('should_be_equal_when_both_optionals_hold_equal_values', () {
      // Arrange
      const first = Optional.of(3);
      const second = Optional.of(3);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });

    test('should_not_be_equal_when_optionals_hold_different_values', () {
      // Arrange
      const first = Optional.of(3);
      const second = Optional.of(4);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isFalse);
    });

    test('should_be_equal_when_both_optionals_are_empty', () {
      // Arrange
      const first = Optional<int>.empty();
      const second = Optional<int>.empty();

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });

    test(
      'should_not_be_equal_when_one_optional_is_present_and_the_other_empty',
      () {
        // Arrange
        const present = Optional.of(3);
        const empty = Optional<int>.empty();

        // Act
        final presentEqualsEmpty = present == empty;
        final emptyEqualsPresent = empty == present;

        // Assert
        expect(presentEqualsEmpty, isFalse);
        expect(emptyEqualsPresent, isFalse);
      },
    );

    test('should_describe_itself_when_converted_to_text', () {
      // Arrange
      const present = Optional.of(3);
      const empty = Optional<int>.empty();

      // Act
      final presentText = present.toString();
      final emptyText = empty.toString();

      // Assert
      expect(presentText, 'Optional.of(3)');
      expect(emptyText, 'Optional.empty()');
    });
  });
}
