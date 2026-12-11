import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/app/hexablock_app.dart';
import 'package:hexablock_app/frameworks/l10n/generated/app_localizations.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('should_use_hexa_theme_when_app_starts', (tester) async {
    // Arrange
    const app = HexaBlockApp(home: Scaffold());

    // Act
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // Assert
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).extension<HexaTheme>(), HexaTheme.dark);
  });

  testWidgets('should_not_show_the_debug_label_when_the_app_opens', (
    tester,
  ) async {
    // Arrange
    const app = HexaBlockApp(home: Scaffold());

    // Act
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // Assert
    expect(find.byType(CheckedModeBanner), findsNothing);
    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.debugShowCheckedModeBanner, isFalse);
  });

  testWidgets('should_use_chosen_language_when_locale_is_given', (
    tester,
  ) async {
    // Arrange
    const app = HexaBlockApp(locale: Locale('es'), home: Scaffold());

    // Act
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // Assert
    final context = tester.element(find.byType(Scaffold));
    expect(AppLocalizations.of(context).homeSettingsTooltip, 'Ajustes');
  });
}
