import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/l10n/generated/app_localizations_en.dart';
import 'package:hexablock_app/frameworks/l10n/generated/app_localizations_es.dart';
import 'package:hexablock_app/frameworks/l10n/keyed_texts.dart';

void main() {
  final english = AppLocalizationsEn();
  final spanish = AppLocalizationsEs();

  test('should_return_the_english_text_when_the_key_is_known', () {
    // Arrange
    const key = 'stat.pieces';

    // Act
    final text = keyedText(english, key);

    // Assert
    expect(text, 'PIECES');
  });

  test('should_return_the_spanish_text_when_the_language_is_spanish', () {
    // Arrange
    const key = 'stat.moves';

    // Act
    final text = keyedText(spanish, key);

    // Assert
    expect(text, 'MOVIMIENTOS');
  });

  test('should_fill_the_placeholders_when_the_key_takes_arguments', () {
    // Arrange
    const args = {'points': 300};

    // Act
    final text = keyedText(english, 'message.pointsGained', args: args);

    // Assert
    expect(text, '+300 POINTS');
  });

  test('should_return_the_key_when_there_is_no_text_for_it', () {
    // Arrange
    const key = 'stat.unknown';

    // Act
    final text = keyedText(english, key);

    // Assert
    expect(text, key);
  });

  test('should_name_every_shipped_game_in_both_languages', () {
    // Arrange
    const ids = ['hexa-lines', 'hexa-fit', 'hexa-sort', 'hexa-merge'];

    // Act
    final titles = [
      for (final id in ids) variantTitle(english, GameId(id)),
      for (final id in ids) variantTitle(spanish, GameId(id)),
    ];
    final hints = [
      for (final id in ids) variantHint(english, GameId(id)),
      for (final id in ids) variantHint(spanish, GameId(id)),
    ];

    // Assert
    expect(titles.where((text) => text.startsWith('variant.')), isEmpty);
    expect(hints.where((text) => text.startsWith('variant.')), isEmpty);
  });

  test('should_show_the_key_when_a_game_has_no_title', () {
    // Arrange
    const id = GameId('hexa-new');

    // Act
    final title = variantTitle(english, id);

    // Assert
    expect(title, 'variant.hexa-new.title');
  });
}
