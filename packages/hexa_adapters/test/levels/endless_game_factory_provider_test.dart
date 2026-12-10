import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';

void main() {
  group('EndlessGameFactoryProvider', () {
    test('should_give_its_factory_when_no_level_is_asked', () async {
      // Arrange
      final factory = HexaLinesFactory();
      final provider = EndlessGameFactoryProvider(factory);

      // Act
      final result = await provider.factoryFor(const Optional.empty());

      // Assert
      expect(valueOf(result), same(factory));
    });

    test('should_fail_level_not_found_when_a_level_is_asked', () async {
      // Arrange
      final provider = EndlessGameFactoryProvider(HexaLinesFactory());

      // Act
      final result = await provider.factoryFor(
        const Optional.of(LevelId('hexa-lines-01')),
      );

      // Assert
      expect(errorOf(result), AdapterErrors.levelNotFound);
    });
  });
}
