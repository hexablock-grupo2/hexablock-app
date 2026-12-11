import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations_delegates.dart';
import '../l10n/generated/app_localizations.dart';
import '../l10n/supported_locales.dart';
import '../presentation/widgets/alert_layer.dart';
import '../presentation/widgets/redraw_on_resume.dart';
import '../presentation/widgets/texture_layer.dart';
import '../theme/hexa_theme.dart';

/// App shell: theme, languages and the first screen. What [home] is and
/// which data it uses is decided by the composition root (lib/main.dart).
class HexaBlockApp extends StatelessWidget {
  const HexaBlockApp({
    super.key,
    required this.home,
    this.locale,
    this.theme = HexaTheme.dark,
    this.navigatorKey,
    this.alertKey,
    this.playSound = _silent,
    this.navigatorObservers = const [],
  });

  static void _silent(String sound) {}

  final Widget home;

  /// Chosen language; null follows the device.
  final Locale? locale;

  /// The look of every screen.
  final HexaTheme theme;
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Key of the layer that shows the alert cards above every screen.
  final GlobalKey<AlertLayerState>? alertKey;

  /// Plays a sound effect by id, for the alert cards.
  final void Function(String sound) playSound;

  /// Watchers of the route changes.
  final List<NavigatorObserver> navigatorObservers;

  @override
  Widget build(BuildContext context) {
    return RedrawOnResume(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: buildHexaThemeData(theme),
        locale: locale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        navigatorKey: navigatorKey,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: _statusBarOver(theme.brightness),
          child: AlertLayer(
            key: alertKey,
            playSound: playSound,
            child: TextureLayer(child: child ?? const SizedBox.shrink()),
          ),
        ),
        navigatorObservers: navigatorObservers,
        home: home,
      ),
    );
  }

  /// Light icons over a dark theme, dark icons over a light one.
  static SystemUiOverlayStyle _statusBarOver(Brightness background) =>
      SystemUiOverlayStyle(
        statusBarBrightness: background,
        statusBarIconBrightness: switch (background) {
          Brightness.dark => Brightness.light,
          Brightness.light => Brightness.dark,
        },
      );
}
