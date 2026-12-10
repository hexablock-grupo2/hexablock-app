import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/l10n/generated/app_localizations_en.dart';
import 'package:hexablock_app/frameworks/l10n/generated/app_localizations_es.dart';
import 'package:hexablock_app/frameworks/l10n/keyed_texts.dart';

import '../../support/app_rig.dart';

void main() {
  for (final l10n in [AppLocalizationsEn(), AppLocalizationsEs()]) {
    appTest('should_name_and_explain_every_game_when_it_is_registered '
        '(${l10n.localeName})', (rig) async {
      // Arrange
      await rig.open();
      final ids = [
        for (final game in rig.games.all()) game.descriptor().gameId,
      ];

      // Act
      final texts = [
        for (final id in ids) ...[
          variantTitle(l10n, id),
          variantHint(l10n, id),
        ],
      ];

      // Assert
      expect(texts, hasLength(8));
      expect(texts, everyElement(isNotEmpty));
      expect(texts, everyElement(isNot(startsWith('variant.'))));
    });
  }
}
