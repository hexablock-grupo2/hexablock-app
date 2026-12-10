import 'package:hexa_common/hexa_common.dart';
import 'package:test/test.dart';

void main() {
  group('Optional equality', () {
    test('should_be_equal_both_ways_when_both_optionals_are_empty_with_different_types', () {
      // Arrange
      // Typed as Object: the point is comparing optionals of unrelated types.
      const Object emptyString = Optional<String>.empty();
      const Object emptyInt = Optional<int>.empty();
      const Object emptyNever = Empty<Never>();

      // Act
      final stringVsInt = emptyString == emptyInt;
      final intVsString = emptyInt == emptyString;
      final stringVsNever = emptyString == emptyNever;
      final neverVsString = emptyNever == emptyString;

      // Assert
      expect(stringVsInt, isTrue);
      expect(intVsString, isTrue);
      expect(stringVsNever, isTrue);
      expect(neverVsString, isTrue);
    });

    test('should_have_same_hash_when_empty_optionals_are_equal', () {
      // Arrange
      const Optional<String> emptyString = Optional<String>.empty();
      const Optional<Never> emptyNever = Empty<Never>();

      // Act
      final equal = emptyString == emptyNever;
      final sameHash = emptyString.hashCode == emptyNever.hashCode;

      // Assert
      expect(equal, isTrue);
      expect(sameHash, isTrue);
    });

    test('should_be_equal_both_ways_when_present_values_are_equal_with_'
        'different_types', () {
      // Arrange
      const Optional<Object> asObject = Optional<Object>.of('a');
      const Optional<String> asString = Optional<String>.of('a');

      // Act
      final objectVsString = asObject == asString;
      final stringVsObject = asString == asObject;

      // Assert
      expect(objectVsString, isTrue);
      expect(stringVsObject, isTrue);
      expect(asObject.hashCode, equals(asString.hashCode));
    });

    test('should_not_be_equal_when_present_values_differ', () {
      // Arrange
      const Optional<String> first = Optional<String>.of('a');
      const Optional<String> second = Optional<String>.of('b');

      // Act
      final firstVsSecond = first == second;
      final secondVsFirst = second == first;

      // Assert
      expect(firstVsSecond, isFalse);
      expect(secondVsFirst, isFalse);
    });

    test('should_not_be_equal_when_one_is_empty_and_the_other_is_present', () {
      // Arrange
      const Optional<String> empty = Optional<String>.empty();
      const Optional<String> present = Optional<String>.of('a');

      // Act
      final emptyVsPresent = empty == present;
      final presentVsEmpty = present == empty;

      // Assert
      expect(emptyVsPresent, isFalse);
      expect(presentVsEmpty, isFalse);
    });
  });
}
