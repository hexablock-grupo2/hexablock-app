import 'package:material_ui/material_ui.dart';

import '../../adapters/presentation/common/result.dart';
import '../../adapters/presentation/home/home_view_model.dart';
import '../navigation/app_navigator.dart';
import '../presentation/home/home_screen.dart';
import 'app_dependencies.dart';
import 'hexablock_app.dart';

/// Root of the running app: reads the saved language, switches it live when
/// the settings change it, and shows the home screen wired to the navigator.
class HexaBlockRoot extends StatefulWidget {
  const HexaBlockRoot({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<HexaBlockRoot> createState() => _HexaBlockRootState();
}

class _HexaBlockRootState extends State<HexaBlockRoot> {
  late final AppNavigator _navigator;
  late final HomeViewModel _home;

  /// Null follows the device language.
  String? _languageCode;

  /// True for dark mode, false for light mode.
  bool _isDark = true;

  @override
  void initState() {
    super.initState();
    final deps = widget.dependencies;
    _navigator = AppNavigator(
      deps, 
      onLanguageChanged: _setLanguage,
      onThemeChanged: _setThemeMode,
      );
    _home = HomeViewModel(catalog: deps.catalog);
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final result = await widget.dependencies.settings.settings();
    if (result case Success(:final value)) {
      if (!mounted) return;
      setState(() {
        _languageCode = value.languageCode;
        _isDark = value.isDark;
      });
    }
  }

  void _setLanguage(String? code) {
    if (mounted) setState(() => _languageCode = code);
  }

  void _setThemeMode(bool isDark) {
    if (mounted) setState(() => _isDark = isDark);
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.dependencies;
    final code = _languageCode;
    return HexaBlockApp(
      isDark: _isDark,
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
  }
}
