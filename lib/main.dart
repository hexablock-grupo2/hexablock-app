// Composition root (ADR-0002): the only place that picks concrete classes.
// Today it wires fake data; when the engine exists, swap FakeVariantCatalog
// for the real catalog here without touching any screen.

import 'package:material_ui/material_ui.dart';

import 'adapters/presentation/fakes/fake_variant_catalog.dart';
import 'adapters/presentation/home/home_view_model.dart';
import 'frameworks/app/hexablock_app.dart';
import 'frameworks/l10n/generated/app_localizations.dart';
import 'frameworks/presentation/home/home_screen.dart';
import 'frameworks/presentation/variant_hint.dart';

/// Translated hint per variant id. A fifth variant adds one entry here.
final Map<String, VariantHint> variantHints = {
  'hexa-lines': (l10n) => l10n.variantHintLines,
  'hexa-fit': (l10n) => l10n.variantHintFit,
  'hexa-sort': (l10n) => l10n.variantHintSort,
  'hexa-merge': (l10n) => l10n.variantHintMerge,
};

void main() {
  final homeViewModel = HomeViewModel(const FakeVariantCatalog());
  runApp(
    HexaBlockApp(
      home: Builder(
        builder: (context) => HomeScreen(
          viewModel: homeViewModel,
          variantHints: variantHints,
          // Game and settings screens do not exist yet.
          onOpenVariant: (_) => _showComingSoon(context),
          onOpenSettings: () => _showComingSoon(context),
        ),
      ),
    ),
  );
}

void _showComingSoon(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).comingSoon)),
    );
}
