import 'package:material_ui/material_ui.dart';

import '../../adapters/presentation/home/home_view_model.dart';
import '../navigation/app_navigator.dart';
import '../presentation/home/home_screen.dart';
import '../presentation/view_model_notifier.dart';
import 'app_dependencies.dart';
import 'hexablock_app.dart';

/// Root of the running app: loads the settings, applies the chosen language
/// live and shows the home screen wired to the navigator.
class HexaBlockRoot extends StatefulWidget {
  const HexaBlockRoot({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<HexaBlockRoot> createState() => _HexaBlockRootState();
}

class _HexaBlockRootState extends State<HexaBlockRoot> {
  late final AppNavigator _navigator;
  late final HomeViewModel _home;
  late final ViewModelNotifier _settings;

  @override
  void initState() {
    super.initState();
    final deps = widget.dependencies;
    _navigator = AppNavigator(deps);
    _home = HomeViewModel(catalog: deps.catalog);
    _settings = ViewModelNotifier(deps.settings);
    deps.settings.load();
  }

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.dependencies;
    return ListenableBuilder(
      listenable: _settings,
      builder: (context, _) {
        final code = deps.settings.settings.languageCode;
        return HexaBlockApp(
          locale: code == null ? null : Locale(code),
          navigatorKey: _navigator.navigatorKey,
          scaffoldMessengerKey: _navigator.messengerKey,
          home: HomeScreen(
            viewModel: _home,
            variantHints: deps.variantHints,
            onOpenVariant: _navigator.openVariant,
            onOpenSettings: _navigator.openSettings,
            onOpenLeaderboard: _navigator.openLeaderboard,
            onOpenAccount: _navigator.openAccount,
          ),
        );
      },
    );
  }
}
