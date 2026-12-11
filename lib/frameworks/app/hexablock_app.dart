import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations_delegates.dart';
import '../l10n/generated/app_localizations.dart';
import '../l10n/supported_locales.dart';
import '../theme/hexa_theme.dart';

/// App shell: theme, languages and the first screen. What [home] is and
/// which data it uses is decided by the composition root (lib/main.dart).
class HexaBlockApp extends StatelessWidget {
  const HexaBlockApp({
    super.key,
    required this.home,
    this.isDark = true,
    this.locale,
    this.navigatorKey,
    this.scaffoldMessengerKey,
  });

  final Widget home;
  /// True for dark theme, false for light theme.
  final bool isDark;

  /// Chosen language; null follows the device.
  final Locale? locale;
  final GlobalKey<NavigatorState>? navigatorKey;
  final GlobalKey<ScaffoldMessengerState>? scaffoldMessengerKey;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: isDark
          ? buildHexaThemeData(HexaTheme.dark, Brightness.dark)
          : buildHexaThemeData(HexaTheme.light, Brightness.light),
      locale: locale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: scaffoldMessengerKey,
      home: home,
    );
  }
}
