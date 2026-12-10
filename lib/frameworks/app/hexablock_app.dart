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
    this.locale,
    this.navigatorKey,
    this.scaffoldMessengerKey,
    this.navigatorObservers = const [],
  });

  final Widget home;

  /// Chosen language; null follows the device.
  final Locale? locale;
  final GlobalKey<NavigatorState>? navigatorKey;
  final GlobalKey<ScaffoldMessengerState>? scaffoldMessengerKey;

  /// Watchers of the route changes.
  final List<NavigatorObserver> navigatorObservers;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: buildHexaThemeData(),
      locale: locale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: scaffoldMessengerKey,
      navigatorObservers: navigatorObservers,
      home: home,
    );
  }
}
