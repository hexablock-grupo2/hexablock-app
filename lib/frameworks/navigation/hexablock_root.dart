import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../app/hexablock_app.dart';
import '../presentation/welcome/welcome_screen.dart';
import '../presentation/widgets/alert_layer.dart';
import '../presentation/widgets/observed_builder.dart';
import '../theme/hexa_themes.dart';
import 'app_dependencies.dart';
import 'app_navigator.dart';

/// The app with its screens wired: the welcome screen first, leading into the
/// variant menu, the navigation between screens, and the language and theme
/// the player chose. The settings are already loaded.
class HexaBlockRoot extends StatefulWidget {
  const HexaBlockRoot({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<HexaBlockRoot> createState() => _HexaBlockRootState();
}

class _HexaBlockRootState extends State<HexaBlockRoot> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _alertKey = GlobalKey<AlertLayerState>();
  late final AppNavigator _navigator;

  @override
  void initState() {
    super.initState();
    _navigator = AppNavigator(
      dependencies: widget.dependencies,
      navigatorKey: _navigatorKey,
      alertKey: _alertKey,
      startsAtHome: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = widget.dependencies;
    return ObservedBuilder(
      viewModel: dependencies.settings,
      builder: (context) {
        final locale = switch (dependencies.settings.state.language) {
          Present(value: final code) => Locale(code),
          Empty() => null,
        };
        return HexaBlockApp(
          locale: locale,
          theme: hexaThemeOf(dependencies.settings.state.theme),
          navigatorKey: _navigatorKey,
          alertKey: _alertKey,
          playSound: dependencies.playSound,
          navigatorObservers: [_navigator.observer, _navigator.routes],
          home: WelcomeScreen(
            onStart: _navigator.openHome,
            onLogin: dependencies.online ? _navigator.openAccount : null,
            onRegister: dependencies.online ? _navigator.openRegister : null,
            onSettings: _navigator.openSettings,
          ),
        );
      },
    );
  }
}
