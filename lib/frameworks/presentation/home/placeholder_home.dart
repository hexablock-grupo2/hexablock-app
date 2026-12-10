import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// Temporary first screen: shows the app title until the real home screen
/// replaces it.
class PlaceholderHome extends StatelessWidget {
  const PlaceholderHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          AppLocalizations.of(context).appTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
    );
  }
}
