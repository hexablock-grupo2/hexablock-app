import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations_delegates.dart';
import 'package:hexablock_app/frameworks/l10n/generated/app_localizations.dart';
import 'package:hexablock_app/frameworks/l10n/supported_locales.dart';
import 'package:material_ui/material_ui.dart';

/// Minimal app that shows one translated text, so the test checks which
/// language was resolved without depending on any screen.
Widget _probeApp() {
  return MaterialApp(
    supportedLocales: appSupportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
    home: Builder(
      builder: (context) =>
          Text(AppLocalizations.of(context).homeSettingsTooltip),
    ),
  );
}

Future<void> _pumpWithDeviceLocale(WidgetTester tester, Locale locale) async {
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(_probeApp());
  await tester.pumpAndSettle();
}

Set<String> _messageKeys(String path) {
  final json =
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return json.keys.where((key) => !key.startsWith('@')).toSet();
}

void main() {
  testWidgets('should_use_spanish_when_device_locale_is_spanish', (
    tester,
  ) async {
    // Arrange
    const deviceLocale = Locale('es', 'VE');

    // Act
    await _pumpWithDeviceLocale(tester, deviceLocale);

    // Assert
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('should_use_english_when_device_locale_is_english', (
    tester,
  ) async {
    // Arrange
    const deviceLocale = Locale('en', 'US');

    // Act
    await _pumpWithDeviceLocale(tester, deviceLocale);

    // Assert
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('should_fall_back_to_english_when_device_locale_is_unsupported', (
    tester,
  ) async {
    // Arrange
    const deviceLocale = Locale('fr', 'FR');

    // Act
    await _pumpWithDeviceLocale(tester, deviceLocale);

    // Assert
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('should_find_all_delegates_when_app_uses_spanish', (
    tester,
  ) async {
    // Arrange
    const deviceLocale = Locale('es');

    // Act
    await _pumpWithDeviceLocale(tester, deviceLocale);

    // Assert
    // A missing Material/Cupertino delegate is reported as a FlutterError
    // ("not supported by all of its localization delegates").
    expect(tester.takeException(), isNull);
  });

  test('should_have_same_keys_when_comparing_spanish_and_english_arb', () {
    // Arrange
    const arbDir = 'lib/frameworks/l10n/arb';

    // Act
    final english = _messageKeys('$arbDir/app_en.arb');
    final spanish = _messageKeys('$arbDir/app_es.arb');

    // Assert
    expect(spanish, english);
  });
}
